package it.corradoignoti.dnstoolkit.ping

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Cancel
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material3.Card
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.SegmentedButton
import androidx.compose.material3.SegmentedButtonDefaults
import androidx.compose.material3.SingleChoiceSegmentedButtonRow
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
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import it.corradoignoti.dnstoolkit.R
import it.corradoignoti.dnstoolkit.ui.components.CountStepper
import it.corradoignoti.dnstoolkit.ui.components.QueryTextField
import it.corradoignoti.dnstoolkit.ui.components.StartStopButtons
import java.util.Locale

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun PingScreen(modifier: Modifier = Modifier, viewModel: PingViewModel = viewModel()) {
    var host by rememberSaveable { mutableStateOf("") }
    var type by rememberSaveable { mutableStateOf(PingType.ICMP) }
    var count by rememberSaveable { mutableIntStateOf(4) }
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
            .padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp),
    ) {
        QueryTextField(
            value = host,
            onValueChange = { host = it },
            label = stringResource(R.string.host_or_ip_label),
            onSearch = ::start,
            onClear = { host = "" },
        )
        Text(
            stringResource(R.string.ping_type),
            style = MaterialTheme.typography.labelLarge,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
        )
        SingleChoiceSegmentedButtonRow(modifier = Modifier.fillMaxWidth()) {
            PingType.entries.forEachIndexed { index, entry ->
                SegmentedButton(
                    selected = entry == type,
                    onClick = { type = entry },
                    shape = SegmentedButtonDefaults.itemShape(index, PingType.entries.size),
                    enabled = !state.isRunning,
                ) {
                    Text(entry.name)
                }
            }
        }
        CountStepper(
            label = stringResource(R.string.ping_packets),
            value = count,
            range = 1..20,
            onValueChange = { count = it },
            enabled = !state.isRunning,
        )

        StartStopButtons(
            isRunning = state.isRunning,
            canStart = canStart,
            onStart = ::start,
            onStop = viewModel::stop,
        )

        PingStatusCard(state)
        if (state.replies.isNotEmpty()) PingResultsCard(state)
    }
}

@Composable
private fun PingStatusCard(state: PingUiState) {
    val message = when (val status = state.status) {
        PingStatus.Idle -> return
        is PingStatus.Resolving -> stringResource(R.string.status_resolving, status.host)
        is PingStatus.HostNotFound -> stringResource(R.string.status_host_not_found, status.host)
        is PingStatus.Running -> stringResource(
            R.string.ping_status_running, status.type.name, status.address, status.sequence, status.count,
        )
        PingStatus.Completed -> stringResource(R.string.ping_status_completed)
        PingStatus.Aborted -> stringResource(R.string.ping_status_aborted)
    }
    Card(modifier = Modifier.fillMaxWidth()) {
        Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            if (state.isRunning) LinearProgressIndicator(Modifier.fillMaxWidth())
            Text(message, style = MaterialTheme.typography.bodyMedium)
            if (state.fellBackToTcp) {
                Text(
                    stringResource(R.string.ping_icmp_unavailable),
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
            }
        }
    }
}

@Composable
private fun PingResultsCard(state: PingUiState) {
    Card(modifier = Modifier.fillMaxWidth()) {
        Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Text(stringResource(R.string.results), style = MaterialTheme.typography.titleMedium)
            state.statistics?.let { StatisticsGrid(it) }
            Text(stringResource(R.string.ping_packet_details), style = MaterialTheme.typography.titleSmall)
            Column {
                state.replies.forEachIndexed { index, reply ->
                    if (index > 0) HorizontalDivider()
                    ReplyRow(reply)
                }
            }
        }
    }
}

@Composable
private fun StatisticsGrid(statistics: PingStatistics) {
    val colors = MaterialTheme.colorScheme
    val tiles = buildList {
        add(Triple(stringResource(R.string.ping_stat_packets), "${statistics.received}/${statistics.total}", colors.primary))
        add(
            Triple(
                stringResource(R.string.ping_stat_loss),
                String.format(Locale.ROOT, "%.1f%%", statistics.lossPercent),
                if (statistics.lost > 0) colors.error else colors.primary,
            ),
        )
        statistics.minMs?.let { add(Triple(stringResource(R.string.ping_stat_min), formatMs(it), colors.tertiary)) }
        statistics.maxMs?.let { add(Triple(stringResource(R.string.ping_stat_max), formatMs(it), colors.tertiary)) }
        statistics.avgMs?.let { add(Triple(stringResource(R.string.ping_stat_avg), formatMs(it), colors.tertiary)) }
    }
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        tiles.chunked(2).forEach { row ->
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                row.forEach { (title, value, color) -> StatTile(title, value, color, Modifier.weight(1f)) }
                if (row.size == 1) Spacer(Modifier.weight(1f))
            }
        }
    }
}

@Composable
private fun StatTile(title: String, value: String, color: Color, modifier: Modifier = Modifier) {
    Surface(color = MaterialTheme.colorScheme.surfaceContainerHighest, shape = MaterialTheme.shapes.medium, modifier = modifier) {
        Column(modifier = Modifier.padding(vertical = 10.dp), horizontalAlignment = Alignment.CenterHorizontally) {
            Text(title, style = MaterialTheme.typography.labelMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
            Text(value, style = MaterialTheme.typography.titleMedium, color = color)
        }
    }
}

@Composable
private fun ReplyRow(reply: PingReply) {
    Row(modifier = Modifier.padding(vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
        Icon(
            if (reply.success) Icons.Filled.CheckCircle else Icons.Filled.Cancel,
            contentDescription = null,
            tint = if (reply.success) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.error,
        )
        Spacer(Modifier.width(12.dp))
        Text(
            stringResource(R.string.ping_sequence, reply.sequence),
            style = MaterialTheme.typography.bodyMedium,
            modifier = Modifier.weight(1f),
        )
        Text(
            reply.rttMs?.let(::formatMs) ?: stringResource(R.string.timeout),
            style = MaterialTheme.typography.bodyMedium,
            color = if (reply.success) MaterialTheme.colorScheme.onSurface else MaterialTheme.colorScheme.error,
        )
    }
}

internal fun formatMs(ms: Double): String = String.format(Locale.ROOT, "%.0f ms", ms)
