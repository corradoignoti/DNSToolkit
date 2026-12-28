package it.corradoignoti.dnstoolkit.whois

import it.corradoignoti.dnstoolkit.network.Ipv4
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.net.Inet6Address
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.Socket
import java.nio.ByteBuffer
import java.nio.charset.CharacterCodingException
import java.nio.charset.CodingErrorAction

/** A WHOIS answer together with the server that gave it. */
data class WhoisResponse(val server: String, val text: String)

/** WHOIS over raw TCP port 43 (no HTTP API), ported from the iOS WhoisService. */
object WhoisService {
    private const val PORT = 43
    private const val CONNECT_TIMEOUT_MS = 10_000
    private const val READ_TIMEOUT_MS = 20_000

    /** Domains go to the server for their TLD; IP addresses follow the registry referral chain. */
    suspend fun lookup(query: String): WhoisResponse = withContext(Dispatchers.IO) {
        val trimmed = query.trim()
        if (isIpAddress(trimmed)) {
            lookupIp(trimmed)
        } else {
            val server = WhoisServerMap.server(trimmed)
            WhoisResponse(server, query(trimmed, server))
        }
    }

    /**
     * IANA tells which RIR (ARIN, RIPE, APNIC, LACNIC, AFRINIC) manages the block, then the RIR is
     * queried. ARIN may in turn refer to another RIR for transferred blocks (one more hop).
     */
    private fun lookupIp(ip: String): WhoisResponse {
        val ianaResponse = query(ip, WhoisServerMap.DEFAULT_SERVER)
        val rir = referralServer(ianaResponse) ?: return WhoisResponse(WhoisServerMap.DEFAULT_SERVER, ianaResponse)
        val rirResponse = query(ip, rir)
        val next = referralServer(rirResponse)
        return if (next != null && !next.equals(rir, ignoreCase = true)) {
            WhoisResponse(next, query(ip, next))
        } else {
            WhoisResponse(rir, rirResponse)
        }
    }

    /** Sends one query and reads the whole response. Blocking. */
    fun query(query: String, server: String): String {
        Socket().use { socket ->
            socket.connect(InetSocketAddress(server, PORT), CONNECT_TIMEOUT_MS)
            socket.soTimeout = READ_TIMEOUT_MS
            socket.getOutputStream().apply {
                write("$query\r\n".toByteArray(Charsets.UTF_8))
                flush()
            }
            return decode(socket.getInputStream().readBytes())
        }
    }

    /**
     * Extracts the referred WHOIS server (`refer:`/`whois:` in IANA responses,
     * `ReferralServer: whois://...` in ARIN responses). rwhois:// and other schemes are skipped.
     */
    fun referralServer(response: String): String? {
        val prefixes = listOf("refer:", "whois:", "referralserver:")
        for (rawLine in response.lineSequence()) {
            val line = rawLine.trim()
            val prefix = prefixes.firstOrNull { line.startsWith(it, ignoreCase = true) } ?: continue
            var value = line.substring(prefix.length).trim()
            if (value.startsWith("whois://", ignoreCase = true)) {
                value = value.substring("whois://".length)
            } else if ("://" in value) {
                continue
            }
            // Drop any port or trailing path.
            val host = value.split(':', '/').first()
            if (host.isNotEmpty()) return host
        }
        return null
    }

    /** Strict UTF-8 first; ISO-8859-1 (e.g. LACNIC) as a fallback, since it decodes any byte sequence. */
    fun decode(bytes: ByteArray): String = try {
        Charsets.UTF_8.newDecoder()
            .onMalformedInput(CodingErrorAction.REPORT)
            .onUnmappableCharacter(CodingErrorAction.REPORT)
            .decode(ByteBuffer.wrap(bytes))
            .toString()
    } catch (_: CharacterCodingException) {
        String(bytes, Charsets.ISO_8859_1)
    }

    fun isIpAddress(value: String): Boolean {
        if (Ipv4.parse(value) != null) return true
        // Only hex digits, colons and dots: parsing such a literal never triggers a DNS lookup.
        if (':' !in value || !value.all { it.lowercaseChar() in "0123456789abcdef:." }) {
            return false
        }
        return runCatching { InetAddress.getByName(value) is Inet6Address }.getOrDefault(false)
    }
}
