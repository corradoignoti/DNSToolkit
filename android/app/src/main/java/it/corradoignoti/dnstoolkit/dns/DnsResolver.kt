package it.corradoignoti.dnstoolkit.dns

import it.corradoignoti.dnstoolkit.util.Http
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.net.URLEncoder

/** Record types offered in the UI, as on iOS. */
enum class DnsRecordType { A, AAAA, NS, MX, TXT }

data class DnsRecord(val name: String, val type: String, val ttl: Int, val data: String)

/** Resolves records through Cloudflare DNS-over-HTTPS (JSON API). */
object DnsResolver {
    private const val ENDPOINT = "https://cloudflare-dns.com/dns-query"

    suspend fun resolve(host: String, type: DnsRecordType): List<DnsRecord> = withContext(Dispatchers.IO) {
        val name = URLEncoder.encode(host.trim(), "UTF-8")
        val body = Http.get("$ENDPOINT?name=$name&type=${type.name}", accept = "application/dns-json")
        parseResponse(body)
    }

    fun parseResponse(body: String): List<DnsRecord> {
        val answers = JSONObject(body).optJSONArray("Answer") ?: return emptyList()
        return (0 until answers.length()).map { index ->
            val answer = answers.getJSONObject(index)
            DnsRecord(
                name = answer.optString("name"),
                type = recordTypeName(answer.optInt("type")),
                ttl = answer.optInt("TTL"),
                data = answer.optString("data"),
            )
        }
    }

    fun recordTypeName(type: Int): String = when (type) {
        1 -> "A"
        2 -> "NS"
        5 -> "CNAME"
        6 -> "SOA"
        12 -> "PTR"
        15 -> "MX"
        16 -> "TXT"
        28 -> "AAAA"
        33 -> "SRV"
        255 -> "ANY"
        else -> "TYPE$type"
    }
}
