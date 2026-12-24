package it.corradoignoti.dnstoolkit

import androidx.annotation.StringRes
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Dns
import androidx.compose.material.icons.outlined.Hub
import androidx.compose.material.icons.outlined.NetworkPing
import androidx.compose.material.icons.outlined.Route
import androidx.compose.material.icons.outlined.TravelExplore
import androidx.compose.ui.graphics.vector.ImageVector

/** The five top-level tabs, in the same order as the iOS app. */
enum class AppTab(@param:StringRes val titleRes: Int, val icon: ImageVector) {
    Dns(R.string.tab_dns, Icons.Outlined.Dns),
    Whois(R.string.tab_whois, Icons.Outlined.TravelExplore),
    Ping(R.string.tab_ping, Icons.Outlined.NetworkPing),
    Trace(R.string.tab_trace, Icons.Outlined.Route),
    Network(R.string.tab_network, Icons.Outlined.Hub),
}
