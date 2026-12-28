package it.corradoignoti.dnstoolkit.network.netmask

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.fail
import org.junit.Test

class NetmaskCalculatorTest {

    private fun assertError(input: String, expected: NetmaskError) {
        try {
            NetmaskCalculator.calculate(input)
            fail("Expected $expected for \"$input\"")
        } catch (e: NetmaskException) {
            assertEquals(expected, e.error)
        }
    }

    @Test
    fun prefixNotation() {
        val r = NetmaskCalculator.calculate("192.168.1.15/24")
        assertEquals("192.168.1.0", r.networkAddress)
        assertEquals("255.255.255.0", r.subnetMask)
        assertNull(r.providedMaskPrefix)
        assertEquals("192.168.1.255", r.broadcastAddress)
        assertEquals("192.168.1.1", r.firstUsableHost)
        assertEquals("192.168.1.254", r.lastUsableHost)
        assertEquals(HostRangeKind.Normal, r.hostRangeKind)
        assertEquals(IpClass.C, r.ipClass)
        assertEquals(AddressScope.Private, r.scope)
        assertEquals(24, r.prefixLength)
        assertEquals("0.0.0.255", r.wildcardMask)
        assertEquals(254L, r.usableHosts)
    }

    @Test
    fun usableHostsAtTheEdges() {
        assertEquals(1L, NetmaskCalculator.calculate("10.0.0.1/32").usableHosts)
        assertEquals(2L, NetmaskCalculator.calculate("10.0.0.1/31").usableHosts)
        assertEquals(4_294_967_294L, NetmaskCalculator.calculate("10.0.0.1/0").usableHosts)
        assertEquals(16, NetmaskCalculator.calculate("10.1.2.3 255.255.0.0").prefixLength)
    }

    @Test
    fun allSupportedFormatsGiveTheSameNetwork() {
        listOf("10.1.2.3/255.255.0.0", "10.1.2.3 255.255.0.0", "10.1.2.3 16", " 10.1.2.3 / 16 ").forEach {
            val r = NetmaskCalculator.calculate(it)
            assertEquals(it, "10.1.0.0", r.networkAddress)
            assertEquals(it, "10.1.255.255", r.broadcastAddress)
        }
        assertEquals(16, NetmaskCalculator.calculate("10.1.2.3/255.255.0.0").providedMaskPrefix)
        assertNull(NetmaskCalculator.calculate("10.1.2.3 16").providedMaskPrefix)
    }

    @Test
    fun edgePrefixes() {
        val host = NetmaskCalculator.calculate("8.8.8.8/32")
        assertEquals(HostRangeKind.SingleHost, host.hostRangeKind)
        assertEquals("8.8.8.8", host.firstUsableHost)
        assertEquals(AddressScope.Public, host.scope)
        assertEquals(IpClass.A, host.ipClass)

        val p2p = NetmaskCalculator.calculate("172.16.0.1/31")
        assertEquals(HostRangeKind.PointToPoint, p2p.hostRangeKind)
        assertEquals("172.16.0.0", p2p.firstUsableHost)
        assertEquals("172.16.0.1", p2p.lastUsableHost)
        assertEquals(AddressScope.Private, p2p.scope)

        val all = NetmaskCalculator.calculate("1.2.3.4/0")
        assertEquals("0.0.0.0", all.networkAddress)
        assertEquals("0.0.0.0", all.subnetMask)
        assertEquals("255.255.255.255", all.broadcastAddress)
    }

    @Test
    fun classesAndScopes() {
        assertEquals(IpClass.ALoopback, NetmaskCalculator.calculate("127.0.0.1/8").ipClass)
        assertEquals(IpClass.B, NetmaskCalculator.calculate("169.254.1.1/16").ipClass)
        assertEquals(AddressScope.LinkLocal, NetmaskCalculator.calculate("169.254.1.1/16").scope)
        assertEquals(AddressScope.Public, NetmaskCalculator.calculate("172.32.0.1/16").scope)
        assertEquals(IpClass.DMulticast, NetmaskCalculator.calculate("224.0.0.1/4").ipClass)
        assertEquals(IpClass.EExperimental, NetmaskCalculator.calculate("250.0.0.1/4").ipClass)
        assertEquals(IpClass.SpecialReserved, NetmaskCalculator.calculate("0.0.0.0/8").ipClass)
    }

    @Test
    fun invalidInputs() {
        assertError("", NetmaskError.InvalidFormat)
        assertError("192.168.1.1", NetmaskError.InvalidFormat)
        assertError("192.168.1.1/", NetmaskError.InvalidFormat)
        assertError("192.168.1.1 24 extra", NetmaskError.InvalidFormat)
        assertError("192.168.1/24", NetmaskError.InvalidIpv4)
        assertError("192.168.1.256/24", NetmaskError.InvalidIpv4)
        assertError("192.168.1.1/33", NetmaskError.InvalidPrefix)
        assertError("192.168.1.1/-1", NetmaskError.InvalidPrefix)
        assertError("192.168.1.1/255.0.255.0", NetmaskError.InvalidMask)
        assertError("192.168.1.1/255.255.0", NetmaskError.InvalidIpv4)
    }
}
