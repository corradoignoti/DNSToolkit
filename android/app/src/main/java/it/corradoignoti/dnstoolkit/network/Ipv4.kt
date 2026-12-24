package it.corradoignoti.dnstoolkit.network

/** IPv4 helpers working on 32-bit unsigned addresses. */
object Ipv4 {
    /** Parses a dotted-quad address ("192.168.1.15"); returns null if it is not valid. */
    fun parse(value: String): UInt? {
        val parts = value.split('.')
        if (parts.size != 4) return null
        var result = 0u
        for (part in parts) {
            if (part.isEmpty() || part.length > 3 || !part.all { it in '0'..'9' }) return null
            val octet = part.toInt()
            if (octet > 255) return null
            result = (result shl 8) or octet.toUInt()
        }
        return result
    }

    fun format(value: UInt): String =
        "${(value shr 24) and 0xFFu}.${(value shr 16) and 0xFFu}.${(value shr 8) and 0xFFu}.${value and 0xFFu}"

    /** Mask with the given number of leading one bits (0...32). */
    fun maskFromPrefix(prefix: Int): UInt {
        require(prefix in 0..32) { "Prefix out of range: $prefix" }
        return if (prefix == 0) 0u else UInt.MAX_VALUE shl (32 - prefix)
    }

    /** Prefix length of a contiguous mask, or null if the mask is not contiguous. */
    fun prefixFromMask(mask: UInt): Int? {
        val prefix = mask.inv().countLeadingZeroBits()
        return if (maskFromPrefix(prefix) == mask) prefix else null
    }
}
