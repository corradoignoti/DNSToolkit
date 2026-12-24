package it.corradoignoti.dnstoolkit.network.lan

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Lan
import androidx.compose.material.icons.outlined.Loop
import androidx.compose.material.icons.outlined.SettingsEthernet
import androidx.compose.material.icons.outlined.SignalCellularAlt
import androidx.compose.material.icons.outlined.VpnLock
import androidx.compose.material.icons.outlined.Wifi
import androidx.compose.material.icons.outlined.WifiOff
import androidx.compose.material3.Card
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.pulltorefresh.PullToRefreshBox
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import it.corradoignoti.dnstoolkit.R
import it.corradoignoti.dnstoolkit.ui.components.ResultRow

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun LanScreen(modifier: Modifier = Modifier, viewModel: LanViewModel = viewModel()) {
    val state by viewModel.state.collectAsStateWithLifecycle()

    when {
        state.isLoading -> Box(modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
            CircularProgressIndicator()
        }
        else -> PullToRefreshBox(
            isRefreshing = state.isRefreshing,
            onRefresh = viewModel::refresh,
            modifier = modifier.fillMaxSize(),
        ) {
            if (state.interfaces.isEmpty()) {
                EmptyInterfaces()
            } else {
                LazyColumn(
                    contentPadding = PaddingValues(16.dp),
                    verticalArrangement = Arrangement.spacedBy(12.dp),
                    modifier = Modifier.fillMaxSize(),
                ) {
                    items(state.interfaces, key = { it.name }) { InterfaceCard(it) }
                }
            }
        }
    }
}

@Composable
private fun EmptyInterfaces() {
    // Scrollable so pull-to-refresh still works on an empty list.
    LazyColumn(Modifier.fillMaxSize(), verticalArrangement = Arrangement.Center,
        horizontalAlignment = Alignment.CenterHorizontally) {
        item {
            Icon(Icons.Outlined.WifiOff, contentDescription = null, modifier = Modifier.size(48.dp),
                tint = MaterialTheme.colorScheme.onSurfaceVariant)
            Text(stringResource(R.string.lan_empty), style = MaterialTheme.typography.titleMedium,
                modifier = Modifier.padding(top = 12.dp))
        }
    }
}

@Composable
private fun InterfaceCard(info: NetworkInterfaceInfo) {
    Card(modifier = Modifier.fillMaxWidth()) {
        Column(modifier = Modifier.padding(16.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Icon(info.type.icon, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
                Spacer(Modifier.width(12.dp))
                Column(Modifier.weight(1f)) {
                    Text(info.name, style = MaterialTheme.typography.titleMedium)
                    Text(
                        stringResource(info.type.labelRes),
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                    )
                }
                if (info.isActive) {
                    ActiveBadge()
                }
            }
            HorizontalDivider(Modifier.padding(vertical = 8.dp))
            info.addresses.forEach { address ->
                ResultRow(
                    label = if (address.isIpv4) "IPv4" else "IPv6",
                    value = "${address.address}/${address.prefixLength}",
                )
                address.subnetMask?.let { ResultRow(stringResource(R.string.lan_subnet_mask), it) }
            }
        }
    }
}

/** Non-interactive tonal badge marking the active interface. */
@Composable
private fun ActiveBadge() {
    Surface(
        color = MaterialTheme.colorScheme.primaryContainer,
        contentColor = MaterialTheme.colorScheme.onPrimaryContainer,
        shape = MaterialTheme.shapes.small,
    ) {
        Text(
            text = stringResource(R.string.lan_active),
            style = MaterialTheme.typography.labelLarge,
            modifier = Modifier.padding(horizontal = 12.dp, vertical = 6.dp),
        )
    }
}

private val InterfaceType.icon: ImageVector
    get() = when (this) {
        InterfaceType.Wifi -> Icons.Outlined.Wifi
        InterfaceType.Cellular -> Icons.Outlined.SignalCellularAlt
        InterfaceType.Ethernet -> Icons.Outlined.SettingsEthernet
        InterfaceType.Vpn -> Icons.Outlined.VpnLock
        InterfaceType.Loopback -> Icons.Outlined.Loop
        InterfaceType.Other -> Icons.Outlined.Lan
    }

private val InterfaceType.labelRes: Int
    get() = when (this) {
        InterfaceType.Wifi -> R.string.lan_type_wifi
        InterfaceType.Cellular -> R.string.lan_type_cellular
        InterfaceType.Ethernet -> R.string.lan_type_ethernet
        InterfaceType.Vpn -> R.string.lan_type_vpn
        InterfaceType.Loopback -> R.string.lan_type_loopback
        InterfaceType.Other -> R.string.lan_type_other
    }
