package it.corradoignoti.dnstoolkit.icmp

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import java.nio.ByteBuffer
import java.nio.ByteOrder

class IcmpPacketTest {

    @Test
    fun echoRequestV4HasValidChecksum() {
        val packet = IcmpPacket.echoRequest(sequence = 0x1234, ipv6 = false, identifier = 0xABCD)
        assertEquals(IcmpPacket.ECHO_REQUEST_V4, IcmpPacket.type(packet, 0))
        assertEquals(0x1234, IcmpPacket.sequence(packet, 0))
        // A packet that includes its own checksum sums to zero.
        assertEquals(0, IcmpPacket.checksum(packet))
    }

    @Test
    fun echoRequestV6LeavesChecksumToKernel() {
        val packet = IcmpPacket.echoRequest(sequence = 7, ipv6 = true)
        assertEquals(IcmpPacket.ECHO_REQUEST_V6, IcmpPacket.type(packet, 0))
        assertEquals(0, packet[2].toInt() or packet[3].toInt())
    }

    @Test
    fun icmpOffsetSkipsIpv4Header() {
        val withIpHeader = ByteArray(28).also { it[0] = 0x45; it[20] = 11 }
        assertEquals(20, IcmpPacket.icmpOffset(withIpHeader, withIpHeader.size))
        assertEquals(IcmpPacket.TIME_EXCEEDED_V4, IcmpPacket.type(withIpHeader, 20))
        assertEquals(0, IcmpPacket.icmpOffset(ByteArray(8), 8))
        assertNull(IcmpPacket.icmpOffset(ByteArray(4), 4))
    }

    @Test
    fun parsesExtendedErrorWithOffender() {
        val data = ByteBuffer.allocate(32).order(ByteOrder.LITTLE_ENDIAN).apply {
            putInt(113) // ee_errno (EHOSTUNREACH)
            put(2) // SO_EE_ORIGIN_ICMP
            put(11) // time exceeded
            put(0) // code
            put(0) // pad
            putInt(0)
            putInt(0)
            putShort(2) // AF_INET
            putShort(0) // port
            put(byteArrayOf(192.toByte(), 168.toByte(), 1, 1))
        }.array()
        val error = IcmpPacket.parseExtendedError(data, ByteOrder.LITTLE_ENDIAN)!!
        assertEquals(11, error.type)
        assertEquals("192.168.1.1", error.offender?.hostAddress)
    }

    @Test
    fun ignoresNonIcmpErrors() {
        val data = ByteArray(16).also { it[4] = 1 } // SO_EE_ORIGIN_LOCAL
        assertNull(IcmpPacket.parseExtendedError(data, ByteOrder.LITTLE_ENDIAN))
    }
}
