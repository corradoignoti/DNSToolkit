package it.corradoignoti.dnstoolkit

import androidx.annotation.DrawableRes
import androidx.annotation.StringRes

/** The five top-level tabs, in the same order as the iOS app. */
enum class AppTab(
    @param:StringRes val titleRes: Int,
    @param:StringRes val subtitleRes: Int,
    @param:DrawableRes val iconRes: Int,
) {
    Dns(R.string.tab_dns, R.string.tab_dns_subtitle, R.drawable.ic_tab_dns),
    Whois(R.string.tab_whois, R.string.tab_whois_subtitle, R.drawable.ic_tab_whois),
    Ping(R.string.tab_ping, R.string.tab_ping_subtitle, R.drawable.ic_tab_ping),
    Trace(R.string.tab_trace, R.string.tab_trace_subtitle, R.drawable.ic_tab_trace),
    Network(R.string.tab_network, R.string.tab_network_subtitle, R.drawable.ic_tab_network),
}
