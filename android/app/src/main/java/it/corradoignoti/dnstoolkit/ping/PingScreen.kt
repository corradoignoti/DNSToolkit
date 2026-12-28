package it.corradoignoti.dnstoolkit.ping

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material.icons.filled.Stop
import androidx.compose.material.icons.outlined.Check
import androidx.compose.material.icons.outlined.Close
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.rememberVectorPainter
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import it.corradoignoti.dnstoolkit.R
import it.corradoignoti.dnstoolkit.ui.components.AppCard
import it.corradoignoti.dnstoolkit.ui.components.ErrorCard
import it.corradoignoti.dnstoolkit.ui.components.FieldActionTextButton
import it.corradoignoti.dnstoolkit.ui.components.PillStepper
import it.corradoignoti.dnstoolkit.ui.components.PillTabs
import it.corradoignoti.dnstoolkit.ui.components.SearchField
import it.corradoignoti.dnstoolkit.ui.components.TagLabel
import it.corradoignoti.dnstoolkit.ui.theme.BrandDeepBlue
import it.corradoignoti.dnstoolkit.ui.theme.BrandLightBlue
import it.corradoignoti.dnstoolkit.ui.theme.BrandOrange
import it.corradoignoti.dnstoolkit.ui.theme.mono
import java.util.Locale

/** Secondary text and lines on the deep blue live card. */
private val OnLiveMuted = Color(0xFFCFDCFF)
private val LiveTimeout = Color(0xFFFFB4AB)

@Composable
fun PingScreen(modifier: Modifier = Modifier, viewModel: PingViewModel = viewModel()) {
    var host by rememberSaveable { mutableStateOf("") }
    var type by rememberSaveable { mutableStateOf(PingType.ICMP) }
    var count by rememberSaveable { mutableIntStateOf(10) }
    val state by viewModel.state.collectAsStateWithLifecycle()
    val focusManager = LocalFocusManager.current
    val canStart = host.isNotBlank() && !state.isRunning

    fun start() {
        if (!canStart) return
        focusManager.clearFocus()
        viewModel.start(host.trim(), type, count)
    }

    Column(
        modifier = modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 20.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        SearchField(
            value = host,
            onValueChange = { host = it },
            label = stringResource(R.string.host_or_ip_label),
            leadingIcon = painterResource(R.drawable.ic_tab_ping),
            onSubmit = ::start,
            enabled = !state.isRunning,
            imeAction = ImeAction.Go,
            onClear = { host = "" },
        ) {
            FieldActionTextButton(
                icon = rememberVectorPainter(Icons.Filled.PlayArrow),
                text = stringResource(R.string.action_start),
                onClick = ::start,
                enabled = canStart,
            )
        }

        Row(horizontalArrangement = Arrangement.spacedBy(10.dp), verticalAlignment = Alignment.CenterVertically) {
            PillTabs(
                options = PingType.entries.map { it.name },
                selectedIndex = type.ordinal,
                onSelect = { type = PingType.entries[it] },
                enabled = !state.isRunning,
                modifier = Modifier.weight(1f),
            )
            PillStepper(
                value = count,
                range = 1..20,
                onValueChange = { count = it },
                label = stringResource(R.string.ping_packets),
                enabled = !state.isRunning,
            )
        }

        when (val status = state.status) {
            is PingStatus.HostNotFound -> ErrorCard(stringResource(R.string.status_host_not_found, status.host))
            is PingStatus.Resolving -> {
                Text(
                    stringResource(R.string.status_resolving, status.host),
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
                LinearProgressIndicator(Modifier.fillMaxWidth())
            }
            else -> if (state.address != null) LiveCard(state)
        }

        if (state.isRunning && state.address != null) {
            Button(
                onClick = viewModel::stop,
                colors = ButtonDefaults.buttonColors(
                    containerColor = MaterialTheme.colorScheme.error,
                    contentColor = MaterialTheme.colorScheme.onError,
                ),
                modifier = Modifier
                    .fillMaxWidth()
                    .heightIn(min = 52.dp),
            ) {
                Icon(Icons.Filled.Stop, contentDescription = null, modifier = Modifier.size(ButtonDefaults.IconSize))
                Spacer(Modifier.size(ButtonDefaults.IconSpacing))
                Text(stringResource(R.string.action_stop))
            }
        }

        if (state.replies.isNotEmpty()) RepliesCard(state)
    }
}

/** Deep blue card with the running average, a bar per packet and min/max/loss. */
@Composable
private fun LiveCard(state: PingUiState) {
    val statistics = PingStatistics.from(state.replies)
    Surface(color = BrandDeepBlue, contentColor = Color.White, shape = MaterialTheme.shapes.extraLarge) {
        Column(Modifier.fillMaxWidth().padding(20.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                val (labelRes, dot) = when (state.status) {
                    is PingStatus.Running -> R.string.ping_live_running to BrandOrange
                    PingStatus.Aborted -> R.string.ping_live_aborted to LiveTimeout
                    else -> R.string.ping_live_completed to BrandLightBlue
                }
                TagLabel(
                    text = stringResource(labelRes),
                    containerColor = Color.White.copy(alpha = 0.14f),
                    contentColor = Color.White,
                    dotColor = dot,
                )
                Spacer(Modifier.weight(1f))
                Text(
                    stringResource(R.string.ping_live_progress, state.address.orEmpty(), state.replies.size, state.count),
                    style = MaterialTheme.typography.bodySmall.mono(),
                    color = OnLiveMuted,
                )
            }
            Row(verticalAlignment = Alignment.Bottom) {
                Text(
                    statistics.avgMs?.let { String.format(Locale.ROOT, "%.0f", it) } ?: "–",
                    style = MaterialTheme.typography.displayMedium.mono(FontWeight.SemiBold).copy(letterSpacing = (-1).sp),
                )
                Spacer(Modifier.width(8.dp))
                Text(
                    stringResource(R.string.ping_average_unit),
                    style = MaterialTheme.typography.bodyLarge,
                    color = OnLiveMuted,
                    modifier = Modifier.padding(bottom = 8.dp),
                )
            }
            LatencyBars(state)
            HorizontalDivider(color = Color.White.copy(alpha = 0.18f))
            Row {
                LiveStat(stringResource(R.string.ping_stat_min), statistics.minMs?.let(::formatMs) ?: "–", Modifier.weight(1f))
                LiveStat(stringResource(R.string.ping_stat_max), statistics.maxMs?.let(::formatMs) ?: "–", Modifier.weight(1f))
                LiveStat(
                    stringResource(R.string.ping_stat_loss),
                    String.format(Locale.ROOT, "%.0f %%", statistics.lossPercent),
                    Modifier.weight(1f),
                )
            }
            if (state.fellBackToTcp) {
                Text(stringResource(R.string.ping_icmp_unavailable), style = MaterialTheme.typography.bodySmall, color = OnLiveMuted)
            }
        }
    }
}

/** One bar per packet: height scaled to the slowest reply, the latest in orange, timeouts as short pink stubs. */
@Composable
private fun LatencyBars(state: PingUiState) {
    val maxRtt = state.replies.mapNotNull { it.rttMs }.maxOrNull()?.coerceAtLeast(1.0) ?: 1.0
    val description = stringResource(R.string.ping_latency_chart)
    Row(
        verticalAlignment = Alignment.Bottom,
        horizontalArrangement = Arrangement.spacedBy(4.dp),
        modifier = Modifier
            .fillMaxWidth()
            .height(76.dp)
            .semantics { contentDescription = description },
    ) {
        for (index in 0 until state.count) {
            val reply = state.replies.getOrNull(index)
            val (fraction, color) = when {
                reply == null -> 0.12f to Color.White.copy(alpha = 0.18f)
                reply.rttMs == null -> 0.12f to LiveTimeout
                else -> (reply.rttMs / maxRtt).toFloat().coerceIn(0.1f, 1f) to
                    if (index == state.replies.lastIndex) BrandOrange else BrandLightBlue
            }
            Box(
                Modifier
                    .weight(1f)
                    .fillMaxHeight(fraction)
                    .background(color, RoundedCornerShape(6.dp)),
            )
        }
    }
}

@Composable
private fun LiveStat(label: String, value: String, modifier: Modifier = Modifier) {
    Column(modifier) {
        Text(label, style = MaterialTheme.typography.labelMedium, color = OnLiveMuted)
        Text(value, style = MaterialTheme.typography.titleMedium.mono(FontWeight.SemiBold))
    }
}

/** Every reply, newest first. */
@Composable
private fun RepliesCard(state: PingUiState) {
    AppCard(contentPadding = PaddingValues(horizontal = 16.dp, vertical = 4.dp)) {
        state.replies.asReversed().forEachIndexed { index, reply ->
            if (index > 0) HorizontalDivider(color = MaterialTheme.colorScheme.outlineVariant)
            ReplyRow(reply, state.type ?: PingType.TCP, state.address.orEmpty())
        }
    }
}

@Composable
private fun ReplyRow(reply: PingReply, type: PingType, address: String) {
    val colors = MaterialTheme.colorScheme
    Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.heightIn(min = 44.dp)) {
        Icon(
            if (reply.success) Icons.Outlined.Check else Icons.Outlined.Close,
            contentDescription = null,
            tint = if (reply.success) colors.primary else colors.error,
            modifier = Modifier.size(18.dp),
        )
        Spacer(Modifier.width(12.dp))
        Text(
            "#${reply.sequence}",
            style = MaterialTheme.typography.bodySmall.mono(),
            color = colors.onSurfaceVariant,
            modifier = Modifier.widthIn(min = 32.dp),
        )
        Spacer(Modifier.width(8.dp))
        Text(
            if (reply.success) stringResource(R.string.ping_reply_from, type.name, address) else stringResource(R.string.timeout),
            style = MaterialTheme.typography.bodyMedium,
            color = colors.onSurfaceVariant,
            maxLines = 1,
            modifier = Modifier.weight(1f),
        )
        Text(
            reply.rttMs?.let(::formatMs) ?: "–",
            style = MaterialTheme.typography.bodyLarge.mono(FontWeight.SemiBold),
            color = if (reply.success) colors.onSurface else colors.error,
        )
    }
}

internal fun formatMs(ms: Double): String = String.format(Locale.ROOT, "%.0f ms", ms)
