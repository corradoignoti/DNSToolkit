package it.corradoignoti.dnstoolkit.network.lan

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.text.selection.SelectionContainer
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Lan
import androidx.compose.material.icons.outlined.Loop
import androidx.compose.material.icons.outlined.SettingsEthernet
import androidx.compose.material.icons.outlined.SignalCellularAlt
import androidx.compose.material.icons.outlined.VpnLock
import androidx.compose.material.icons.outlined.Wifi
import androidx.compose.material.icons.outlined.WifiOff
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.pulltorefresh.PullToRefreshBox
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import it.corradoignoti.dnstoolkit.R
import it.corradoignoti.dnstoolkit.ui.components.AppCard
import it.corradoignoti.dnstoolkit.ui.components.CopyIconButton
import it.corradoignoti.dnstoolkit.ui.components.TagLabel
import it.corradoignoti.dnstoolkit.ui.theme.BrandOrange
import it.corradoignoti.dnstoolkit.ui.theme.mono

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
                    contentPadding = PaddingValues(horizontal = 20.dp, vertical = 8.dp),
                    verticalArrangement = Arrangement.spacedBy(12.dp),
                    modifier = Modifier.fillMaxSize(),
                ) {
                    item {
                        val count = state.interfaces.size
                        Text(
                            pluralStringResource(R.plurals.lan_interfaces_count, count, count) +
                                " · " + stringResource(R.string.lan_pull_to_refresh),
                            style = MaterialTheme.typography.bodyMedium,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                            modifier = Modifier.padding(horizontal = 4.dp),
                        )
                    }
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
    val colors = MaterialTheme.colorScheme
    AppCard(contentPadding = PaddingValues(start = 16.dp, end = 6.dp, top = 14.dp, bottom = 6.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.padding(bottom = 6.dp)) {
            Box(
                Modifier
                    .size(40.dp)
                    .background(colors.primaryContainer, MaterialTheme.shapes.small),
                contentAlignment = Alignment.Center,
            ) {
                Icon(info.type.icon, contentDescription = null, tint = colors.onPrimaryContainer, modifier = Modifier.size(22.dp))
            }
            Spacer(Modifier.width(12.dp))
            Column(Modifier.weight(1f)) {
                Text(info.name, style = MaterialTheme.typography.titleMedium.mono(FontWeight.SemiBold))
                Text(stringResource(info.type.labelRes), style = MaterialTheme.typography.bodySmall, color = colors.onSurfaceVariant)
            }
            if (info.isActive) {
                TagLabel(
                    stringResource(R.string.lan_active),
                    containerColor = colors.tertiaryContainer,
                    contentColor = colors.onTertiaryContainer,
                    dotColor = BrandOrange,
                    modifier = Modifier.padding(end = 10.dp),
                )
            }
        }
        info.addresses.forEachIndexed { index, address ->
            if (index > 0) HorizontalDivider(color = colors.outlineVariant, modifier = Modifier.padding(end = 10.dp))
            AddressRow(address)
        }
    }
}

@Composable
private fun AddressRow(address: InterfaceAddressInfo) {
    val colors = MaterialTheme.colorScheme
    val value = "${address.address}/${address.prefixLength}"
    Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.heightIn(min = 48.dp)) {
        Text(
            if (address.isIpv4) "IPv4" else "IPv6",
            style = MaterialTheme.typography.labelMedium,
            color = colors.onSurfaceVariant,
            modifier = Modifier.width(44.dp),
        )
        Column(Modifier.weight(1f).padding(vertical = 6.dp)) {
            SelectionContainer {
                Text(value, style = MaterialTheme.typography.bodyMedium.mono())
            }
            address.subnetMask?.let {
                Text(
                    stringResource(R.string.lan_subnet_mask) + " " + it,
                    style = MaterialTheme.typography.bodySmall,
                    color = colors.onSurfaceVariant,
                )
            }
        }
        CopyIconButton(text = value, label = stringResource(R.string.lan_copy_address))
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
