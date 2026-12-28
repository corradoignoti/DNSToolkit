package it.corradoignoti.dnstoolkit.icmp

import java.net.Inet4Address
import java.net.InetAddress
import java.nio.ByteBuffer
import java.nio.ByteOrder

/** Pure ICMP helpers (no Android dependencies), shared by Ping and Traceroute. */
object IcmpPacket {
    const val ECHO_REPLY_V4 = 0
    const val DESTINATION_UNREACHABLE_V4 = 3
    const val ECHO_REQUEST_V4 = 8
    const val TIME_EXCEEDED_V4 = 11
    const val ECHO_REQUEST_V6 = 128
    const val ECHO_REPLY_V6 = 129

    private const val PAYLOAD_SIZE = 32

    /** Echo request with a 32-byte payload. The kernel rewrites identifier and checksum on ping sockets. */
    fun echoRequest(sequence: Int, ipv6: Boolean, identifier: Int = 0): ByteArray {
        val packet = ByteArray(8 + PAYLOAD_SIZE)
        packet[0] = (if (ipv6) ECHO_REQUEST_V6 else ECHO_REQUEST_V4).toByte()
        packet[4] = (identifier shr 8).toByte()
        packet[5] = identifier.toByte()
        packet[6] = (sequence shr 8).toByte()
        packet[7] = sequence.toByte()
        for (i in 0 until PAYLOAD_SIZE) packet[8 + i] = i.toByte()
        if (!ipv6) {
            val sum = checksum(packet)
            packet[2] = (sum shr 8).toByte()
            packet[3] = sum.toByte()
        }
        return packet
    }

    /** Standard 16-bit one's-complement Internet checksum. */
    fun checksum(data: ByteArray, length: Int = data.size): Int {
        var sum = 0L
        var i = 0
        while (i < length - 1) {
            sum += ((data[i].toInt() and 0xFF) shl 8) or (data[i + 1].toInt() and 0xFF)
            i += 2
        }
        if (i < length) sum += (data[i].toInt() and 0xFF) shl 8
        while (sum shr 16 != 0L) sum = (sum and 0xFFFF) + (sum shr 16)
        return (sum.inv() and 0xFFFF).toInt()
    }

    /** Offset of the ICMP header, skipping a leading IPv4 header if the platform delivers one. */
    fun icmpOffset(buffer: ByteArray, length: Int): Int? {
        if (length <= 0) return null
        val offset = if ((buffer[0].toInt() and 0xF0) == 0x40) (buffer[0].toInt() and 0x0F) * 4 else 0
        return if (length >= offset + 8) offset else null
    }

    fun type(buffer: ByteArray, offset: Int): Int = buffer[offset].toInt() and 0xFF

    fun sequence(buffer: ByteArray, offset: Int): Int =
        ((buffer[offset + 6].toInt() and 0xFF) shl 8) or (buffer[offset + 7].toInt() and 0xFF)

    /** An ICMP error queued on the socket (Linux `struct sock_extended_err` + offender address). */
    data class ExtendedError(val origin: Int, val type: Int, val code: Int, val offender: InetAddress?)

    private const val SO_EE_ORIGIN_ICMP = 2

    /**
     * Parses the IP_RECVERR control message payload: `sock_extended_err` (16 bytes, host byte order)
     * followed by the offender `sockaddr_in` (SO_EE_OFFENDER).
     */
    fun parseExtendedError(data: ByteArray, order: ByteOrder = ByteOrder.nativeOrder()): ExtendedError? {
        if (data.size < 16) return null
        val buffer = ByteBuffer.wrap(data).order(order)
        buffer.int // ee_errno
        val origin = buffer.get().toInt() and 0xFF
        val type = buffer.get().toInt() and 0xFF
        val code = buffer.get().toInt() and 0xFF
        var offender: InetAddress? = null
        if (data.size >= 16 + 8) {
            val family = ByteBuffer.wrap(data, 16, 2).order(order).short.toInt()
            if (family == AF_INET) {
                offender = runCatching { InetAddress.getByAddress(data.copyOfRange(20, 24)) as Inet4Address }.getOrNull()
            }
        }
        return ExtendedError(origin, type, code, offender).takeIf { origin == SO_EE_ORIGIN_ICMP }
    }

    private const val AF_INET = 2
}
