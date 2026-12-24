package it.corradoignoti.dnstoolkit.network.lan

import android.net.ConnectivityManager
import it.corradoignoti.dnstoolkit.network.Ipv4
import java.net.Inet4Address
import java.net.NetworkInterface

enum class InterfaceType { Wifi, Cellular, Ethernet, Vpn, Loopback, Other }

data class InterfaceAddressInfo(
    val address: String,
    val prefixLength: Int,
    val isIpv4: Boolean,
) {
    /** Dotted subnet mask for IPv4 addresses, null for IPv6. */
    val subnetMask: String?
        get() = if (isIpv4 && prefixLength in 0..32) Ipv4.format(Ipv4.maskFromPrefix(prefixLength)) else null
}

data class NetworkInterfaceInfo(
    val name: String,
    val type: InterfaceType,
    /** True for the interface carrying the system's default (active) network. */
    val isActive: Boolean,
    val addresses: List<InterfaceAddressInfo>,
)

/** Lists the local network interfaces that are up, excluding loopback (as on iOS). */
class NetworkInterfaceService(private val connectivityManager: ConnectivityManager?) {

    /** Blocking: call it off the main thread. */
    fun enumerate(): List<NetworkInterfaceInfo> {
        val activeName = connectivityManager?.let { cm ->
            cm.activeNetwork?.let { cm.getLinkProperties(it)?.interfaceName }
        }

        val interfaces = runCatching { NetworkInterface.getNetworkInterfaces()?.toList() }
            .getOrNull()
            .orEmpty()

        return interfaces
            .filter { runCatching { it.isUp && !it.isLoopback }.getOrDefault(false) }
            .mapNotNull { netInterface ->
                val addresses = netInterface.interfaceAddresses
                    .mapNotNull { ifAddress ->
                        val inetAddress = ifAddress.address ?: return@mapNotNull null
                        InterfaceAddressInfo(
                            // Drop the IPv6 scope suffix ("fe80::1%wlan0").
                            address = inetAddress.hostAddress?.substringBefore('%') ?: return@mapNotNull null,
                            prefixLength = ifAddress.networkPrefixLength.toInt(),
                            isIpv4 = inetAddress is Inet4Address,
                        )
                    }
                    .sortedByDescending { it.isIpv4 }
                if (addresses.isEmpty()) {
                    null
                } else {
                    NetworkInterfaceInfo(
                        name = netInterface.name,
                        type = classify(netInterface.name),
                        isActive = netInterface.name == activeName,
                        addresses = addresses,
                    )
                }
            }
            .sortedWith(compareByDescending<NetworkInterfaceInfo> { it.isActive }.thenBy { it.name })
    }

    companion object {
        /** Guesses the interface type from common Android interface names. */
        fun classify(name: String): InterfaceType {
            val lower = name.lowercase()
            return when {
                listOf("tun", "ppp", "ipsec", "wg", "vpn").any { lower.startsWith(it) } -> InterfaceType.Vpn
                listOf("wlan", "wifi", "swlan", "ap").any { lower.startsWith(it) } -> InterfaceType.Wifi
                listOf("rmnet", "ccmni", "pdp", "radio", "seth", "clat").any { it in lower } -> InterfaceType.Cellular
                lower.startsWith("eth") || lower.startsWith("en") -> InterfaceType.Ethernet
                lower.startsWith("lo") -> InterfaceType.Loopback
                else -> InterfaceType.Other
            }
        }
    }
}
