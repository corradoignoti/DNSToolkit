package it.corradoignoti.dnstoolkit.whois

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class WhoisServiceTest {

    @Test
    fun referralFromIanaRefer() {
        val response = "% IANA WHOIS server\n\ninetnum:      8.0.0.0 - 8.255.255.255\nrefer:        whois.arin.net\n"
        assertEquals("whois.arin.net", WhoisService.referralServer(response))
    }

    @Test
    fun referralFromIanaWhoisFieldForIpv6() {
        assertEquals("whois.ripe.net", WhoisService.referralServer("inet6: 2a00::/12\nWHOIS:   whois.ripe.net\n"))
    }

    @Test
    fun referralFromArinReferralServerDropsSchemeAndPort() {
        val response = "NetRange: 1.2.3.0\r\nReferralServer:  whois://whois.apnic.net:43/\r\n"
        assertEquals("whois.apnic.net", WhoisService.referralServer(response))
    }

    @Test
    fun rwhoisReferralsAreSkipped() {
        assertNull(WhoisService.referralServer("ReferralServer: rwhois://rwhois.example.net:4321\n"))
        assertNull(WhoisService.referralServer("domain: example.com\n"))
    }

    @Test
    fun decodeFallsBackToLatin1() {
        assertEquals("città", WhoisService.decode("città".toByteArray(Charsets.UTF_8)))
        val latin1 = byteArrayOf(0x53, 0xE3.toByte(), 0x6F) // "São" in ISO-8859-1
        assertEquals("São", WhoisService.decode(latin1))
    }

    @Test
    fun ipAddressDetection() {
        assertTrue(WhoisService.isIpAddress("8.8.8.8"))
        assertTrue(WhoisService.isIpAddress("2001:4860:4860::8888"))
        assertTrue(WhoisService.isIpAddress("::1"))
        assertFalse(WhoisService.isIpAddress("example.com"))
        assertFalse(WhoisService.isIpAddress("example.com:80"))
        assertFalse(WhoisService.isIpAddress("8.8.8"))
    }

    @Test
    fun serverByTld() {
        assertEquals("whois.nic.it", WhoisServerMap.server("example.IT"))
        assertEquals("whois.verisign-grs.com", WhoisServerMap.server("example.com."))
        assertEquals(WhoisServerMap.DEFAULT_SERVER, WhoisServerMap.server("example.dev"))
    }
}
