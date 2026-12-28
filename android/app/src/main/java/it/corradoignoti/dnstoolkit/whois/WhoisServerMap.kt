package it.corradoignoti.dnstoolkit.whois

/** WHOIS server by TLD, falling back to IANA (same table as iOS). */
object WhoisServerMap {
    const val DEFAULT_SERVER = "whois.iana.org"

    private val servers = mapOf(
        "com" to "whois.verisign-grs.com",
        "net" to "whois.verisign-grs.com",
        "org" to "whois.pir.org",
        "info" to "whois.afilias.net",
        "biz" to "whois.neulevel.biz",
        "eu" to "whois.eu",
        "de" to "whois.denic.de",
        "uk" to "whois.nic.uk",
        "it" to "whois.nic.it",
        "fr" to "whois.nic.fr",
        "nl" to "whois.domain-registry.nl",
        "ch" to "whois.nic.ch",
        "us" to "whois.nic.us",
        "ca" to "whois.cira.ca",
        "xyz" to "whois.nic.xyz",
    )

    fun server(domain: String): String {
        val tld = domain.trim().trimEnd('.').substringAfterLast('.').lowercase()
        return servers[tld] ?: DEFAULT_SERVER
    }
}
