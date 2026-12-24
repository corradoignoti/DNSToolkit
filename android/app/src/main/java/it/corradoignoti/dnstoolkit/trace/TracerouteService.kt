package it.corradoignoti.dnstoolkit.trace

import android.os.Build
import it.corradoignoti.dnstoolkit.icmp.IcmpPacket
import it.corradoignoti.dnstoolkit.icmp.IcmpSocket
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.currentCoroutineContext
import kotlinx.coroutines.ensureActive
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flow
import kotlinx.coroutines.flow.flowOn
import kotlinx.coroutines.withContext
import java.net.Inet4Address
import java.net.InetAddress

/** One hop of the traced route (one entry per TTL value). */
data class TraceHop(
    val ttl: Int,
    /** Address of the router that answered; null if every probe timed out. */
    val ipAddress: String?,
    /** Reverse-DNS name of [ipAddress], when a PTR record exists. */
    val hostname: String?,
    /** Round-trip time of each probe; null entries are timeouts. */
    val rttsMs: List<Double?>,
    /** True when the destination answered (echo reply) or reported unreachable. */
    val reachedDestination: Boolean,
)

/**
 * Real ICMP traceroute, as on iOS: echo requests on an unprivileged ping socket with increasing
 * IP_TTL. Routers' "time exceeded" errors arrive on the socket error queue (IP_RECVERR), which is
 * read with Os.recvmsg, so this needs Android 12 (API 31). IPv4 only.
 */
object TracerouteService {
    val isSupported: Boolean get() = Build.VERSION.SDK_INT >= Build.VERSION_CODES.S

    suspend fun resolveIpv4(host: String): Inet4Address? = withContext(Dispatchers.IO) {
        runCatching { InetAddress.getAllByName(host).filterIsInstance<Inet4Address>().firstOrNull() }.getOrNull()
    }

    fun trace(destination: Inet4Address, maxHops: Int, probesPerHop: Int, timeoutMs: Int): Flow<TraceHop> = flow {
        IcmpSocket.open(destination).use { socket ->
            socket.enableErrorQueue()
            var sequence = 0
            for (ttl in 1..maxHops) {
                currentCoroutineContext().ensureActive()
                socket.setTtl(ttl)
                val rtts = mutableListOf<Double?>()
                var hopAddress: InetAddress? = null
                var reached = false
                repeat(probesPerHop) {
                    currentCoroutineContext().ensureActive()
                    sequence = (sequence + 1) and 0xFFFF
                    when (val probe = socket.probe(destination, sequence, timeoutMs, readErrors = true)) {
                        is IcmpSocket.Probe.Reply -> {
                            rtts += probe.rttMs
                            hopAddress = probe.from
                            reached = true
                        }
                        is IcmpSocket.Probe.Error -> {
                            rtts += probe.rttMs
                            if (probe.from != null) hopAddress = probe.from
                            if (probe.type == IcmpPacket.DESTINATION_UNREACHABLE_V4) reached = true
                        }
                        IcmpSocket.Probe.Timeout -> rtts += null
                    }
                }
                val address = hopAddress
                emit(
                    TraceHop(
                        ttl = ttl,
                        ipAddress = address?.hostAddress,
                        hostname = address?.let(::reverseDns),
                        rttsMs = rtts,
                        reachedDestination = reached,
                    ),
                )
                if (reached) break
            }
        }
    }.flowOn(Dispatchers.IO)

    /** Best-effort reverse DNS; null when there is no PTR record. */
    private fun reverseDns(address: InetAddress): String? {
        val numeric = address.hostAddress
        val name = runCatching { InetAddress.getByAddress(address.address).canonicalHostName }.getOrNull()
        return name?.takeIf { it.isNotEmpty() && it != numeric }
    }
}
