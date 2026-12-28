package it.corradoignoti.dnstoolkit.network.myip

import it.corradoignoti.dnstoolkit.util.Http
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.net.URLEncoder

/** Public IP and request details from ifconfig.me (`all.json`). */
data class IpInfo(
    val ipAddr: String,
    val userAgent: String?,
    val port: String?,
    val method: String?,
    val encoding: String?,
    val via: String?,
    val forwarded: String?,
    val language: String?,
)

/** Geolocation from ipinfo.io. */
data class GeoInfo(
    val city: String?,
    val region: String?,
    val country: String?,
    val org: String?,
    val postal: String?,
    val timezone: String?,
    val latitude: Double?,
    val longitude: Double?,
) {
    /** "City, Region, Country", skipping empty fields. */
    val locationSummary: String
        get() = listOfNotNull(city, region, country).filter { it.isNotEmpty() }.joinToString(", ")
}

object MyIpService {
    suspend fun fetchIpInfo(): IpInfo = withContext(Dispatchers.IO) {
        val json = JSONObject(Http.get("https://ifconfig.me/all.json"))
        IpInfo(
            ipAddr = json.getString("ip_addr"),
            userAgent = json.stringOrNull("user_agent"),
            port = json.stringOrNull("port"),
            method = json.stringOrNull("method"),
            encoding = json.stringOrNull("encoding"),
            via = json.stringOrNull("via"),
            forwarded = json.stringOrNull("forwarded"),
            language = json.stringOrNull("language"),
        )
    }

    suspend fun fetchGeoInfo(ip: String): GeoInfo = withContext(Dispatchers.IO) {
        val json = JSONObject(Http.get("https://ipinfo.io/${URLEncoder.encode(ip, "UTF-8")}/json"))
        val coordinates = json.stringOrNull("loc")?.split(',')?.mapNotNull { it.trim().toDoubleOrNull() }
        GeoInfo(
            city = json.stringOrNull("city"),
            region = json.stringOrNull("region"),
            country = json.stringOrNull("country"),
            org = json.stringOrNull("org"),
            postal = json.stringOrNull("postal"),
            timezone = json.stringOrNull("timezone"),
            latitude = coordinates?.getOrNull(0)?.takeIf { coordinates.size == 2 },
            longitude = coordinates?.getOrNull(1)?.takeIf { coordinates.size == 2 },
        )
    }

    private fun JSONObject.stringOrNull(key: String): String? =
        if (has(key) && !isNull(key)) optString(key).takeIf { it.isNotEmpty() } else null
}
