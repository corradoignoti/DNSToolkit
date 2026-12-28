package it.corradoignoti.dnstoolkit.whois

/** Fields shown in the WHOIS summary card, in display order. */
enum class WhoisField {
    Registrar, Organization, NetRange, Country, Created, Updated, Expires, NameServers,
}

/**
 * Best-effort summary of a raw WHOIS response. Registries use different key names
 * ("Creation Date", "created", "Registered on"...), so each field accepts several keys,
 * listed by priority: a better key wins over an earlier line (ARIN lists "NetName" before
 * "OrgName"). Among equal keys the first line wins. Fields that are not found are missing.
 */
data class WhoisSummary(val fields: Map<WhoisField, String>) {
    val isEmpty: Boolean get() = fields.isEmpty()

    companion object {
        private val keys: Map<WhoisField, List<String>> = mapOf(
            WhoisField.Registrar to listOf("registrar", "sponsoring registrar", "registrar name"),
            WhoisField.Organization to listOf("orgname", "org-name", "organization", "owner", "descr", "netname"),
            WhoisField.NetRange to listOf("netrange", "inetnum", "inet6num", "cidr"),
            WhoisField.Country to listOf("country"),
            WhoisField.Created to listOf("creation date", "created", "created on", "registered on", "registered", "regdate"),
            WhoisField.Updated to listOf("updated date", "last updated", "last-modified", "updated", "changed", "last modified"),
            WhoisField.Expires to listOf(
                "registry expiry date", "registrar registration expiration date", "expiration date",
                "expiry date", "expire date", "expires", "expires on", "paid-till",
            ),
        )
        private val nameServerKeys = listOf("name server", "nserver", "nameserver", "name servers", "nameservers")
        private val isoDate = Regex("""^(\d{4}-\d{2}-\d{2})[T ].*""")

        fun parse(response: String): WhoisSummary {
            // Field -> (priority of the key that matched, value).
            val fields = linkedMapOf<WhoisField, Pair<Int, String>>()
            val nameServers = linkedSetOf<String>()
            var inNameServerBlock = false

            for (rawLine in response.lineSequence()) {
                val line = rawLine.trim()
                // Comments (%, #, >>>) and blank lines end a block-style name server list.
                if (line.isEmpty() || line.startsWith("%") || line.startsWith("#") || line.startsWith(">>>")) {
                    inNameServerBlock = false
                    continue
                }
                val colon = line.indexOf(':')
                val key = if (colon > 0) line.substring(0, colon).trim().lowercase() else null
                val value = if (colon > 0) line.substring(colon + 1).trim() else line

                // Block style (e.g. .it, .uk): "Nameservers" alone, then one server per indented line.
                if (inNameServerBlock && (key == null || rawLine.startsWith(" ") || rawLine.startsWith("\t"))) {
                    if (key == null) nameServers += value.split(' ', '\t').first().lowercase()
                    continue
                }
                inNameServerBlock = false
                if (key == null) {
                    // Block header without a colon ("Nameservers").
                    inNameServerBlock = line.lowercase() in nameServerKeys
                    continue
                }

                if (key in nameServerKeys) {
                    if (value.isEmpty()) {
                        inNameServerBlock = true
                    } else {
                        nameServers += value.split(' ', '\t').first().lowercase().trimEnd('.')
                    }
                    continue
                }
                if (value.isEmpty()) continue
                val (field, names) = keys.entries.firstOrNull { (_, names) -> key in names } ?: continue
                val priority = names.indexOf(key)
                val current = fields[field]
                if (current == null || priority < current.first) fields[field] = priority to normalizeDate(field, value)
            }
            val values = fields.mapValues { it.value.second }.toMutableMap()
            if (nameServers.isNotEmpty()) values[WhoisField.NameServers] = nameServers.joinToString("\n")
            return WhoisSummary(WhoisField.entries.mapNotNull { f -> values[f]?.let { f to it } }.toMap())
        }

        /** Trims ISO timestamps ("2024-08-14T07:01:34Z") to the date. */
        private fun normalizeDate(field: WhoisField, value: String): String {
            if (field != WhoisField.Created && field != WhoisField.Updated && field != WhoisField.Expires) return value
            return isoDate.matchEntire(value)?.groupValues?.get(1) ?: value
        }
    }
}
