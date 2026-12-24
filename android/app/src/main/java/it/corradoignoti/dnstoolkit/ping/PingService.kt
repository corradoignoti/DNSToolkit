package it.corradoignoti.dnstoolkit.ping

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.IOException
import java.net.Inet4Address
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.Socket

enum class PingType { ICMP, TCP }

data class PingReply(val sequence: Int, val rttMs: Double?) {
    val success: Boolean get() = rttMs != null
}

data class PingStatistics(
    val total: Int,
    val received: Int,
    val minMs: Double?,
    val maxMs: Double?,
    val avgMs: Double?,
) {
    val lost: Int get() = total - received
    val lossPercent: Double get() = if (total == 0) 0.0 else lost * 100.0 / total

    companion object {
        fun from(replies: List<PingReply>): PingStatistics {
            val times = replies.mapNotNull { it.rttMs }
            return PingStatistics(
                total = replies.size,
                received = times.size,
                minMs = times.minOrNull(),
                maxMs = times.maxOrNull(),
                avgMs = times.takeIf { it.isNotEmpty() }?.average(),
            )
        }
    }
}

object PingService {
    const val TCP_PORT = 80
    const val ICMP_TIMEOUT_MS = 2_000
    const val TCP_TIMEOUT_MS = 5_000

    /** Resolves [host] with the system resolver, preferring IPv4. Returns null if it cannot be resolved. */
    suspend fun resolve(host: String): InetAddress? = withContext(Dispatchers.IO) {
        runCatching {
            val addresses = InetAddress.getAllByName(host)
            addresses.firstOrNull { it is Inet4Address } ?: addresses.first()
        }.getOrNull()
    }

    /** "TCP ping": time to complete a TCP handshake on port 80, as on iOS. Blocking. */
    fun tcpConnect(address: InetAddress, port: Int = TCP_PORT, timeoutMs: Int = TCP_TIMEOUT_MS): Double? {
        val start = System.nanoTime()
        return try {
            Socket().use { it.connect(InetSocketAddress(address, port), timeoutMs) }
            (System.nanoTime() - start) / 1_000_000.0
        } catch (_: IOException) {
            null
        }
    }
}
