package it.corradoignoti.dnstoolkit.network.myip

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.ContentCopy
import androidx.compose.material.icons.outlined.Map
import androidx.compose.material.icons.outlined.Refresh
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Card
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import it.corradoignoti.dnstoolkit.R
import it.corradoignoti.dnstoolkit.ui.components.ErrorCard
import it.corradoignoti.dnstoolkit.ui.components.ResultRow
import it.corradoignoti.dnstoolkit.util.copyToClipboard

@Composable
fun MyIpScreen(modifier: Modifier = Modifier, viewModel: MyIpViewModel = viewModel()) {
    val state by viewModel.state.collectAsStateWithLifecycle()

    Column(
        modifier = modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp),
    ) {
        if (state.isLoading) LinearProgressIndicator(Modifier.fillMaxWidth())
        state.errorMessage?.let { ErrorCard(stringResource(R.string.error_with_message, it)) }
        state.ipInfo?.let { IpInfoCard(it) }
        state.geoInfo?.let { GeoInfoCard(it) }

        FilledTonalButton(
            onClick = viewModel::refresh,
            enabled = !state.isLoading,
            modifier = Modifier.fillMaxWidth(),
        ) {
            Icon(Icons.Outlined.Refresh, contentDescription = null, modifier = Modifier.size(ButtonDefaults.IconSize))
            Spacer(Modifier.size(ButtonDefaults.IconSpacing))
            Text(stringResource(R.string.myip_refresh))
        }
    }
}

@Composable
private fun IpInfoCard(info: IpInfo) {
    val context = LocalContext.current
    Card(modifier = Modifier.fillMaxWidth()) {
        Column(modifier = Modifier.padding(16.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                ResultRow(stringResource(R.string.myip_ip_address), info.ipAddr, Modifier.weight(1f))
                val copyLabel = stringResource(R.string.myip_copy_ip)
                IconButton(onClick = { copyToClipboard(context, copyLabel, info.ipAddr) }) {
                    Icon(Icons.Outlined.ContentCopy, contentDescription = copyLabel)
                }
            }
            info.userAgent?.let { ResultRow(stringResource(R.string.myip_user_agent), it) }
            info.port?.let { ResultRow(stringResource(R.string.myip_port), it) }
            info.method?.let { ResultRow(stringResource(R.string.myip_method), it) }
            info.encoding?.let { ResultRow(stringResource(R.string.myip_encoding), it) }
            info.via?.let { ResultRow(stringResource(R.string.myip_via), it) }
            info.forwarded?.let { ResultRow(stringResource(R.string.myip_forwarded), it) }
            info.language?.let { ResultRow(stringResource(R.string.myip_language), it) }
            SourceNote(stringResource(R.string.myip_source_ifconfig))
        }
    }
}

@Composable
private fun GeoInfoCard(geo: GeoInfo) {
    val context = LocalContext.current
    Card(modifier = Modifier.fillMaxWidth()) {
        Column(modifier = Modifier.padding(16.dp)) {
            geo.locationSummary.takeIf { it.isNotEmpty() }?.let { ResultRow(stringResource(R.string.myip_location), it) }
            geo.org?.let { ResultRow(stringResource(R.string.myip_organization), it) }
            geo.postal?.let { ResultRow(stringResource(R.string.myip_postal_code), it) }
            geo.timezone?.let { ResultRow(stringResource(R.string.myip_timezone), it) }
            if (geo.latitude != null && geo.longitude != null) {
                OutlinedButton(
                    onClick = {
                        // Hand off to the user's maps app: no map SDK or API key in the app.
                        val label = Uri.encode(geo.city ?: geo.locationSummary)
                        val uri = Uri.parse("geo:${geo.latitude},${geo.longitude}?q=${geo.latitude},${geo.longitude}($label)")
                        try {
                            context.startActivity(Intent(Intent.ACTION_VIEW, uri))
                        } catch (_: ActivityNotFoundException) {
                        }
                    },
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(top = 8.dp),
                ) {
                    Icon(Icons.Outlined.Map, contentDescription = null, modifier = Modifier.size(ButtonDefaults.IconSize))
                    Spacer(Modifier.size(ButtonDefaults.IconSpacing))
                    Text(stringResource(R.string.myip_open_in_maps))
                }
            }
            SourceNote(stringResource(R.string.myip_source_ipinfo))
        }
    }
}

@Composable
private fun SourceNote(text: String) {
    Text(
        text = text,
        style = MaterialTheme.typography.labelSmall,
        color = MaterialTheme.colorScheme.onSurfaceVariant,
        modifier = Modifier.padding(top = 8.dp),
    )
}
