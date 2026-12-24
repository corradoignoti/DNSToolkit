package it.corradoignoti.dnstoolkit.icmp

import android.os.Build
import android.system.ErrnoException
import android.system.Os
import android.system.OsConstants
import android.system.StructMsghdr
import android.system.StructPollfd
import androidx.annotation.RequiresApi
import java.io.Closeable
import java.io.FileDescriptor
import java.net.Inet6Address
import java.net.InetAddress
import java.net.InetSocketAddress
import java.nio.ByteBuffer

/**
 * Unprivileged ICMP datagram ("ping") socket. Android allows apps to open these, so unlike iOS
 * the app can send real ICMP echo requests. All calls block: use them off the main thread.
 */
class IcmpSocket private constructor(private val fd: FileDescriptor, val ipv6: Boolean) : Closeable {

    /** Result of one probe. */
    sealed interface Probe {
        data class Reply(val from: InetAddress, val rttMs: Double) : Probe
        /** ICMP error from a router (time exceeded, unreachable...). */
        data class Error(val from: InetAddress?, val type: Int, val rttMs: Double) : Probe
        data object Timeout : Probe
    }

    fun setTtl(ttl: Int) {
        if (ipv6) {
            Os.setsockoptInt(fd, OsConstants.IPPROTO_IPV6, OsConstants.IPV6_UNICAST_HOPS, ttl)
        } else {
            Os.setsockoptInt(fd, OsConstants.IPPROTO_IP, OsConstants.IP_TTL, ttl)
        }
    }

    /** Queue ICMP errors (time exceeded etc.) on the socket error queue. IPv4 only. */
    fun enableErrorQueue() {
        Os.setsockoptInt(fd, OsConstants.IPPROTO_IP, IP_RECVERR, 1)
    }

    /** Sends an echo request with [sequence] and waits up to [timeoutMs] for the matching answer. */
    fun probe(destination: InetAddress, sequence: Int, timeoutMs: Int, readErrors: Boolean = false): Probe {
        val packet = IcmpPacket.echoRequest(sequence, ipv6)
        val start = System.nanoTime()
        val deadline = start + timeoutMs * 1_000_000L
        try {
            Os.sendto(fd, packet, 0, packet.size, 0, destination, 0)
        } catch (_: ErrnoException) {
            return Probe.Timeout
        }

        val buffer = ByteArray(1500)
        while (true) {
            val remainingMs = ((deadline - System.nanoTime()) / 1_000_000L).toInt()
            if (remainingMs <= 0) return Probe.Timeout
            val pollFd = StructPollfd().apply {
                fd = this@IcmpSocket.fd
                events = OsConstants.POLLIN.toShort()
            }
            val ready = try {
                Os.poll(arrayOf(pollFd), remainingMs)
            } catch (_: ErrnoException) {
                return Probe.Timeout
            }
            if (ready <= 0) return Probe.Timeout
            val elapsedMs = (System.nanoTime() - start) / 1_000_000.0
            val revents = pollFd.revents.toInt()

            if (revents and OsConstants.POLLERR != 0) {
                val error = if (readErrors && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    readError(sequence)
                } else {
                    discardError()
                    null
                }
                if (error != null) return Probe.Error(error.offender, error.type, elapsedMs)
                // A non-blocking read reports (and so clears) a pending socket error, so poll() does not spin.
                ignoreErrors { Os.recvfrom(fd, buffer, 0, buffer.size, MSG_DONTWAIT, null) }
                continue
            }

            if (revents and OsConstants.POLLIN != 0) {
                val source = InetSocketAddress(0)
                val received = try {
                    Os.recvfrom(fd, buffer, 0, buffer.size, MSG_DONTWAIT, source)
                } catch (_: ErrnoException) {
                    continue
                }
                val offset = IcmpPacket.icmpOffset(buffer, received) ?: continue
                val type = IcmpPacket.type(buffer, offset)
                val expected = if (ipv6) IcmpPacket.ECHO_REPLY_V6 else IcmpPacket.ECHO_REPLY_V4
                if (type == expected && IcmpPacket.sequence(buffer, offset) == sequence) {
                    return Probe.Reply(source.address ?: destination, elapsedMs)
                }
            }
        }
    }

    /** Reads one queued ICMP error; returns it only if it refers to the probe with [sequence]. */
    @RequiresApi(Build.VERSION_CODES.S)
    private fun readError(sequence: Int): IcmpPacket.ExtendedError? {
        val payload = ByteBuffer.allocate(512)
        val message = StructMsghdr(InetSocketAddress(0), arrayOf(payload), null, 0)
        val received = try {
            Os.recvmsg(fd, message, MSG_ERRQUEUE or MSG_DONTWAIT)
        } catch (_: ErrnoException) {
            return null
        }
        // The payload is the ICMP header of our original echo request.
        val bytes = ByteArray(received).also { payload.flip(); payload.get(it) }
        val offset = IcmpPacket.icmpOffset(bytes, received) ?: return null
        if (IcmpPacket.sequence(bytes, offset) != sequence) return null
        val cmsg = message.msg_control?.firstOrNull {
            it.cmsg_level == OsConstants.IPPROTO_IP && it.cmsg_type == IP_RECVERR
        } ?: return null
        return IcmpPacket.parseExtendedError(cmsg.cmsg_data)
    }

    /** Drains an error we cannot read on this API level, so poll() does not spin. */
    private fun discardError() {
        ignoreErrors { Os.recvfrom(fd, ByteArray(512), 0, 512, MSG_ERRQUEUE or MSG_DONTWAIT, null) }
    }

    override fun close() {
        ignoreErrors { Os.close(fd) }
    }

    /** Runs a best-effort socket call whose failure is irrelevant. */
    private inline fun ignoreErrors(block: () -> Unit) {
        try {
            block()
        } catch (_: ErrnoException) {
        } catch (_: java.net.SocketException) {
        }
    }

    companion object {
        // Linux constants not exposed by android.system.OsConstants.
        private const val IP_RECVERR = 11
        private const val MSG_ERRQUEUE = 0x2000
        private const val MSG_DONTWAIT = 0x40

        /** Opens a ping socket for the address family of [destination]; throws ErrnoException if not allowed. */
        fun open(destination: InetAddress): IcmpSocket {
            val ipv6 = destination is Inet6Address
            val fd = if (ipv6) {
                Os.socket(OsConstants.AF_INET6, OsConstants.SOCK_DGRAM, OsConstants.IPPROTO_ICMPV6)
            } else {
                Os.socket(OsConstants.AF_INET, OsConstants.SOCK_DGRAM, OsConstants.IPPROTO_ICMP)
            }
            return IcmpSocket(fd, ipv6)
        }
    }
}
