package it.corradoignoti.dnstoolkit.network.netmask

import it.corradoignoti.dnstoolkit.network.Ipv4

enum class NetmaskError { InvalidFormat, InvalidIpv4, InvalidPrefix, InvalidMask }

class NetmaskException(val error: NetmaskError) : Exception(error.name)

enum class IpClass { A, ALoopback, B, C, DMulticast, EExperimental, SpecialReserved }

enum class AddressScope { Public, Private, LinkLocal }

enum class HostRangeKind { Normal, SingleHost, PointToPoint }

data class NetmaskResult(
    val networkAddress: String,
    /** Prefix length in use, whether given as a prefix or derived from a dotted netmask. */
    val prefixLength: Int,
    val subnetMask: String,
    /** Inverse of the subnet mask (Cisco ACL style). */
    val wildcardMask: String,
    /** Prefix derived from a dotted netmask; null when the input already used a prefix. */
    val providedMaskPrefix: Int?,
    val broadcastAddress: String,
    val firstUsableHost: String,
    val lastUsableHost: String,
    val hostRangeKind: HostRangeKind,
    /** Addresses usable by hosts: 2^(32-prefix) - 2, except /31 (2, point-to-point) and /32 (1). */
    val usableHosts: Long,
    val ipClass: IpClass,
    val scope: AddressScope,
)

/** Local subnet calculator; port of the iOS NetmaskCalculator, no network access. */
object NetmaskCalculator {

    /** Supported inputs: "IP/prefix", "IP/netmask", "IP netmask", "IP prefix". */
    fun calculate(input: String): NetmaskResult {
        val (ipRaw, maskRaw) = parseInput(input)
        val ip = Ipv4.parse(ipRaw) ?: throw NetmaskException(NetmaskError.InvalidIpv4)

        val prefix: Int
        val providedMaskPrefix: Int?
        if ('.' in maskRaw) {
            val mask = Ipv4.parse(maskRaw) ?: throw NetmaskException(NetmaskError.InvalidIpv4)
            prefix = Ipv4.prefixFromMask(mask) ?: throw NetmaskException(NetmaskError.InvalidMask)
            providedMaskPrefix = prefix
        } else {
            prefix = maskRaw.takeIf { raw -> raw.isNotEmpty() && raw.all { it in '0'..'9' } }
                ?.toIntOrNull()
                ?.takeIf { it in 0..32 }
                ?: throw NetmaskException(NetmaskError.InvalidPrefix)
            providedMaskPrefix = null
        }

        val mask = Ipv4.maskFromPrefix(prefix)
        val network = ip and mask
        val broadcast = network or mask.inv()

        val (first, last, kind) = when (prefix) {
            32 -> Triple(network, network, HostRangeKind.SingleHost)
            31 -> Triple(network, broadcast, HostRangeKind.PointToPoint)
            else -> Triple(network + 1u, broadcast - 1u, HostRangeKind.Normal)
        }

        return NetmaskResult(
            networkAddress = Ipv4.format(network),
            prefixLength = prefix,
            subnetMask = Ipv4.format(mask),
            wildcardMask = Ipv4.format(mask.inv()),
            providedMaskPrefix = providedMaskPrefix,
            broadcastAddress = Ipv4.format(broadcast),
            firstUsableHost = Ipv4.format(first),
            lastUsableHost = Ipv4.format(last),
            hostRangeKind = kind,
            usableHosts = when (prefix) {
                32 -> 1L
                31 -> 2L
                else -> (1L shl (32 - prefix)) - 2
            },
            ipClass = classify(ip),
            scope = scope(ip),
        )
    }

    private fun parseInput(input: String): Pair<String, String> {
        val trimmed = input.trim()
        if (trimmed.isEmpty()) throw NetmaskException(NetmaskError.InvalidFormat)

        val slashIndex = trimmed.indexOf('/')
        if (slashIndex >= 0) {
            val ipPart = trimmed.substring(0, slashIndex).trim()
            val maskPart = trimmed.substring(slashIndex + 1).trim()
            if (ipPart.isEmpty() || maskPart.isEmpty()) throw NetmaskException(NetmaskError.InvalidFormat)
            return ipPart to maskPart
        }

        val tokens = trimmed.split(' ', '\t').filter { it.isNotEmpty() }
        if (tokens.size != 2) throw NetmaskException(NetmaskError.InvalidFormat)
        return tokens[0] to tokens[1]
    }

    private fun classify(ip: UInt): IpClass = when (((ip shr 24) and 0xFFu).toInt()) {
        in 1..126 -> IpClass.A
        127 -> IpClass.ALoopback
        in 128..191 -> IpClass.B
        in 192..223 -> IpClass.C
        in 224..239 -> IpClass.DMulticast
        in 240..255 -> IpClass.EExperimental
        else -> IpClass.SpecialReserved
    }

    private fun scope(ip: UInt): AddressScope {
        val first = ((ip shr 24) and 0xFFu).toInt()
        val second = ((ip shr 16) and 0xFFu).toInt()
        return when {
            first == 10 -> AddressScope.Private
            first == 172 && second in 16..31 -> AddressScope.Private
            first == 192 && second == 168 -> AddressScope.Private
            first == 169 && second == 254 -> AddressScope.LinkLocal
            else -> AddressScope.Public
        }
    }
}
