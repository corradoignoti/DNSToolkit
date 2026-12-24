package it.corradoignoti.dnstoolkit.network.myip

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.wrapContentSize
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.selection.SelectionContainer
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.ContentCopy
import androidx.compose.material.icons.outlined.Place
import androidx.compose.material.icons.outlined.Refresh
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import it.corradoignoti.dnstoolkit.R
import it.corradoignoti.dnstoolkit.ui.components.AppCard
import it.corradoignoti.dnstoolkit.ui.components.ErrorCard
import it.corradoignoti.dnstoolkit.ui.components.InfoRow
import it.corradoignoti.dnstoolkit.ui.theme.BrandDeepBlue
import it.corradoignoti.dnstoolkit.ui.theme.BrandGradientEnd
import it.corradoignoti.dnstoolkit.ui.theme.BrandGradientStart
import it.corradoignoti.dnstoolkit.ui.theme.mono
import it.corradoignoti.dnstoolkit.util.copyToClipboard

private val OnHeroMuted = Color(0xFFDCE6FF)

@Composable
fun MyIpScreen(modifier: Modifier = Modifier, viewModel: MyIpViewModel = viewModel()) {
    val state by viewModel.state.collectAsStateWithLifecycle()

    Column(
        modifier = modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 20.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp),
    ) {
        state.errorMessage?.let { ErrorCard(stringResource(R.string.error_with_message, it)) }
        if (state.ipInfo != null || state.isLoading) IpHeroCard(state.ipInfo, state.geoInfo)
        state.geoInfo?.let { GeoCard(it) }
        state.ipInfo?.let { RequestCard(it) }

        FilledTonalButton(
            onClick = viewModel::refresh,
            enabled = !state.isLoading,
            colors = ButtonDefaults.filledTonalButtonColors(
                containerColor = MaterialTheme.colorScheme.primaryContainer,
                contentColor = MaterialTheme.colorScheme.onPrimaryContainer,
            ),
            modifier = Modifier
                .fillMaxWidth()
                .heightIn(min = 48.dp),
        ) {
            Icon(Icons.Outlined.Refresh, contentDescription = null, modifier = Modifier.size(ButtonDefaults.IconSize))
            Spacer(Modifier.size(ButtonDefaults.IconSpacing))
            Text(stringResource(R.string.myip_refresh))
        }
    }
}

/** Gradient card (the app icon's colors) with the public IP and its actions. */
@Composable
private fun IpHeroCard(info: IpInfo?, geo: GeoInfo?) {
    val context = LocalContext.current
    Box(
        Modifier
            .fillMaxWidth()
            .clip(MaterialTheme.shapes.extraLarge)
            .background(Brush.linearGradient(listOf(BrandGradientStart, BrandGradientEnd))),
    ) {
        // Decorative globe: drawn in a box that matches the card, so it never sets the card's height.
        Box(Modifier.matchParentSize()) {
            Icon(
                painterResource(R.drawable.ic_globe),
                contentDescription = null,
                tint = Color.White.copy(alpha = 0.12f),
                modifier = Modifier
                    .align(Alignment.TopEnd)
                    .wrapContentSize(Alignment.TopEnd, unbounded = true)
                    .offset(x = 40.dp, y = (-30).dp)
                    .size(190.dp),
            )
        }
        Column(Modifier.padding(20.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
            if (info == null) {
                CircularProgressIndicator(color = Color.White, modifier = Modifier.padding(vertical = 24.dp))
                return@Column
            }
            val ipv6 = ':' in info.ipAddr
            Text(
                stringResource(if (ipv6) R.string.myip_your_ipv6 else R.string.myip_your_ipv4).uppercase(),
                style = MaterialTheme.typography.labelMedium,
                color = OnHeroMuted,
            )
            SelectionContainer {
                Text(
                    info.ipAddr,
                    style = (if (ipv6) MaterialTheme.typography.titleLarge else MaterialTheme.typography.headlineMedium)
                        .mono(FontWeight.SemiBold),
                    color = Color.White,
                    modifier = Modifier.semantics { heading() },
                )
            }
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                val copyLabel = stringResource(R.string.myip_copy_ip)
                Button(
                    onClick = { copyToClipboard(context, copyLabel, info.ipAddr) },
                    colors = ButtonDefaults.buttonColors(containerColor = Color.White, contentColor = BrandDeepBlue),
                    contentPadding = PaddingValues(horizontal = 16.dp),
                ) {
                    Icon(Icons.Outlined.ContentCopy, contentDescription = null, modifier = Modifier.size(ButtonDefaults.IconSize))
                    Spacer(Modifier.size(6.dp))
                    Text(stringResource(R.string.myip_copy))
                }
                if (geo?.latitude != null && geo.longitude != null) {
                    OutlinedButton(
                        onClick = { openInMaps(context, geo) },
                        border = BorderStroke(1.dp, Color.White.copy(alpha = 0.5f)),
                        colors = ButtonDefaults.outlinedButtonColors(contentColor = Color.White),
                        contentPadding = PaddingValues(horizontal = 16.dp),
                    ) {
                        Icon(Icons.Outlined.Place, contentDescription = null, modifier = Modifier.size(ButtonDefaults.IconSize))
                        Spacer(Modifier.size(6.dp))
                        Text(stringResource(R.string.myip_open_in_maps))
                    }
                }
            }
        }
    }
}

/** Hands off to the user's maps app: no map SDK or API key in the app. */
private fun openInMaps(context: android.content.Context, geo: GeoInfo) {
    val label = Uri.encode(geo.city ?: geo.locationSummary)
    val uri = Uri.parse("geo:${geo.latitude},${geo.longitude}?q=${geo.latitude},${geo.longitude}($label)")
    try {
        context.startActivity(Intent(Intent.ACTION_VIEW, uri))
    } catch (_: ActivityNotFoundException) {
    }
}

/** One labelled value of an info card; technical values are monospaced. */
private data class InfoItem(val labelRes: Int, val value: String, val monospace: Boolean = true)

@Composable
private fun GeoCard(geo: GeoInfo) {
    val rows = buildList {
        geo.locationSummary.takeIf { it.isNotEmpty() }?.let { add(InfoItem(R.string.myip_location, it, monospace = false)) }
        geo.org?.let { add(InfoItem(R.string.myip_organization, it, monospace = false)) }
        geo.postal?.let { add(InfoItem(R.string.myip_postal_code, it)) }
        geo.timezone?.let { add(InfoItem(R.string.myip_timezone, it)) }
    }
    if (rows.isEmpty()) return
    InfoCard(R.string.myip_section_location, rows, R.string.myip_source_ipinfo)
}

@Composable
private fun RequestCard(info: IpInfo) {
    val rows = buildList {
        info.userAgent?.let { add(InfoItem(R.string.myip_user_agent, it)) }
        info.port?.let { add(InfoItem(R.string.myip_port, it)) }
        info.method?.let { add(InfoItem(R.string.myip_method, it)) }
        info.encoding?.let { add(InfoItem(R.string.myip_encoding, it)) }
        info.via?.let { add(InfoItem(R.string.myip_via, it)) }
        info.forwarded?.let { add(InfoItem(R.string.myip_forwarded, it)) }
        info.language?.let { add(InfoItem(R.string.myip_language, it)) }
    }
    if (rows.isEmpty()) return
    InfoCard(R.string.myip_section_request, rows, R.string.myip_source_ifconfig)
}

@Composable
private fun InfoCard(titleRes: Int, rows: List<InfoItem>, sourceRes: Int) {
    AppCard(contentPadding = PaddingValues(horizontal = 18.dp, vertical = 14.dp)) {
        Text(
            stringResource(titleRes).uppercase(),
            style = MaterialTheme.typography.labelMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            modifier = Modifier.semantics { heading() },
        )
        rows.forEachIndexed { index, item ->
            if (index > 0) HorizontalDivider(color = MaterialTheme.colorScheme.outlineVariant)
            InfoRow(stringResource(item.labelRes), item.value, monospace = item.monospace)
        }
        Text(
            stringResource(sourceRes),
            style = MaterialTheme.typography.labelSmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            modifier = Modifier.padding(top = 4.dp),
        )
    }
}
