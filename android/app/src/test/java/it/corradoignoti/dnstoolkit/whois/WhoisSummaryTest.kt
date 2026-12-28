package it.corradoignoti.dnstoolkit.whois

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class WhoisSummaryTest {

    @Test
    fun parsesVerisignStyleDomainResponse() {
        val response = """
               Domain Name: EXAMPLE.COM
               Registrar: RESERVED-Internet Assigned Numbers Authority
               Updated Date: 2024-08-14T07:01:34Z
               Creation Date: 1995-08-14T04:00:00Z
               Registry Expiry Date: 2025-08-13T04:00:00Z
               Name Server: A.IANA-SERVERS.NET
               Name Server: B.IANA-SERVERS.NET
            >>> Last update of whois database: 2024-12-24T10:00:00Z <<<
            Creation Date: 2000-01-01T00:00:00Z
        """.trimIndent()

        val summary = WhoisSummary.parse(response)

        assertEquals("RESERVED-Internet Assigned Numbers Authority", summary.fields[WhoisField.Registrar])
        assertEquals("1995-08-14", summary.fields[WhoisField.Created])
        assertEquals("2024-08-14", summary.fields[WhoisField.Updated])
        assertEquals("2025-08-13", summary.fields[WhoisField.Expires])
        assertEquals("a.iana-servers.net\nb.iana-servers.net", summary.fields[WhoisField.NameServers])
    }

    @Test
    fun parsesBlockStyleNameServers() {
        val response = """
            Domain:             example.it
            Created:            2000-01-01 00:00:00
            Expire Date:        2026-01-01

            Nameservers
              dns1.example.net
              dns2.example.net
        """.trimIndent()

        val summary = WhoisSummary.parse(response)

        assertEquals("2000-01-01", summary.fields[WhoisField.Created])
        assertEquals("2026-01-01", summary.fields[WhoisField.Expires])
        assertEquals("dns1.example.net\ndns2.example.net", summary.fields[WhoisField.NameServers])
    }

    @Test
    fun parsesRipeStyleIpResponse() {
        val response = """
            % This is the RIPE Database query service.
            inetnum:        192.0.2.0 - 192.0.2.255
            netname:        EXAMPLE-NET
            country:        IT
            created:        2010-05-01T10:00:00Z
            last-modified:  2020-01-01T00:00:00Z
        """.trimIndent()

        val summary = WhoisSummary.parse(response)

        assertEquals("192.0.2.0 - 192.0.2.255", summary.fields[WhoisField.NetRange])
        assertEquals("EXAMPLE-NET", summary.fields[WhoisField.Organization])
        assertEquals("IT", summary.fields[WhoisField.Country])
        assertEquals("2010-05-01", summary.fields[WhoisField.Created])
        assertEquals("2020-01-01", summary.fields[WhoisField.Updated])
        assertNull(summary.fields[WhoisField.Registrar])
    }

    @Test
    fun preferredKeyWinsOverEarlierLine() {
        val response = """
            NetRange:       8.8.8.0 - 8.8.8.255
            NetName:        GOGL
            OrgName:        Google LLC
        """.trimIndent()

        assertEquals("Google LLC", WhoisSummary.parse(response).fields[WhoisField.Organization])
    }

    @Test
    fun unknownFormatGivesEmptySummary() {
        assertTrue(WhoisSummary.parse("No match for \"NOPE.EXAMPLE\".\n").isEmpty)
    }
}
