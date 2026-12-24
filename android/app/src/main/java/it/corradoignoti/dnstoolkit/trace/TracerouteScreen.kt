package it.corradoignoti.dnstoolkit.trace

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material3.Card
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import it.corradoignoti.dnstoolkit.R
import it.corradoignoti.dnstoolkit.ping.formatMs
import it.corradoignoti.dnstoolkit.ui.components.CountStepper
import it.corradoignoti.dnstoolkit.ui.components.ErrorCard
import it.corradoignoti.dnstoolkit.ui.components.QueryTextField
import it.corradoignoti.dnstoolkit.ui.components.StartStopButtons

@Composable
fun TracerouteScreen(modifier: Modifier = Modifier, viewModel: TracerouteViewModel = viewModel()) {
    var host by rememberSaveable { mutableStateOf("") }
    var maxHops by rememberSaveable { mutableIntStateOf(30) }
    var probesPerHop by rememberSaveable { mutableIntStateOf(3) }
    val state by viewModel.state.collectAsStateWithLifecycle()
    val focusManager = LocalFocusManager.current
    val supported = TracerouteService.isSupported
    val canStart = supported && host.isNotBlank() && !state.isRunning

    fun start() {
        if (!canStart) return
        focusManager.clearFocus()
        viewModel.start(host.trim(), maxHops, probesPerHop)
    }

    Column(
        modifier = modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp),
    ) {
        if (!supported) ErrorCard(stringResource(R.string.trace_requires_android_12))

        QueryTextField(
            value = host,
            onValueChange = { host = it },
            label = stringResource(R.string.host_or_ip_label),
            onSearch = ::start,
            onClear = { host = "" },
        )
        CountStepper(
            label = stringResource(R.string.trace_max_hops),
            value = maxHops,
            range = 1..64,
            onValueChange = { maxHops = it },
            enabled = !state.isRunning,
        )
        CountStepper(
            label = stringResource(R.string.trace_probes_per_hop),
            value = probesPerHop,
            range = 1..5,
            onValueChange = { probesPerHop = it },
            enabled = !state.isRunning,
        )

        StartStopButtons(
            isRunning = state.isRunning,
            canStart = canStart,
            onStart = ::start,
            onStop = viewModel::stop,
        )

        TraceStatusCard(state)
        if (state.hops.isNotEmpty()) RouteCard(state.hops)
    }
}

@Composable
private fun TraceStatusCard(state: TraceUiState) {
    val message = when (val status = state.status) {
        TraceStatus.Idle -> return
        is TraceStatus.Resolving -> stringResource(R.string.status_resolving, status.host)
        is TraceStatus.HostNotFound -> stringResource(R.string.status_host_not_found, status.host)
        is TraceStatus.Tracing -> stringResource(R.string.trace_status_tracing, status.address, status.maxHops) +
            " · " + pluralStringResource(R.plurals.trace_hops, state.hops.size, state.hops.size)
        is TraceStatus.Reached -> stringResource(R.string.trace_status_reached, status.address)
        TraceStatus.NotReached -> stringResource(R.string.trace_status_not_reached)
        TraceStatus.NoResponse -> stringResource(R.string.trace_status_no_response)
        is TraceStatus.Failed -> stringResource(R.string.error_with_message, status.message.orEmpty())
        TraceStatus.Aborted -> stringResource(R.string.trace_status_aborted)
    }
    Card(modifier = Modifier.fillMaxWidth()) {
        Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            if (state.isRunning) LinearProgressIndicator(Modifier.fillMaxWidth())
            Text(message, style = MaterialTheme.typography.bodyMedium)
        }
    }
}

@Composable
private fun RouteCard(hops: List<TraceHop>) {
    Card(modifier = Modifier.fillMaxWidth()) {
        Column(modifier = Modifier.padding(16.dp)) {
            Text(
                stringResource(R.string.trace_route),
                style = MaterialTheme.typography.titleMedium,
                modifier = Modifier.padding(bottom = 4.dp),
            )
            hops.forEachIndexed { index, hop ->
                if (index > 0) HorizontalDivider()
                HopRow(hop)
            }
        }
    }
}

@Composable
private fun HopRow(hop: TraceHop) {
    Row(modifier = Modifier.padding(vertical = 10.dp), verticalAlignment = Alignment.Top) {
        Text(
            text = hop.ttl.toString(),
            style = MaterialTheme.typography.titleMedium,
            color = MaterialTheme.colorScheme.primary,
            textAlign = TextAlign.End,
            modifier = Modifier.widthIn(min = 28.dp),
        )
        Spacer(Modifier.width(12.dp))
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
            when {
                hop.ipAddress == null -> Text(
                    "* * *",
                    style = MaterialTheme.typography.bodyLarge,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
                hop.hostname != null -> {
                    Text(hop.hostname, style = MaterialTheme.typography.bodyLarge)
                    Text(
                        hop.ipAddress,
                        style = MaterialTheme.typography.bodySmall.copy(fontFamily = FontFamily.Monospace),
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                    )
                }
                else -> Text(hop.ipAddress, style = MaterialTheme.typography.bodyLarge.copy(fontFamily = FontFamily.Monospace))
            }
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                hop.rttsMs.forEach { rtt ->
                    Text(
                        rtt?.let(::formatMs) ?: "*",
                        style = MaterialTheme.typography.labelMedium,
                        color = if (rtt == null) MaterialTheme.colorScheme.error else MaterialTheme.colorScheme.onSurface,
                    )
                }
            }
        }
        if (hop.reachedDestination) {
            Icon(
                Icons.Filled.CheckCircle,
                contentDescription = stringResource(R.string.trace_destination),
                tint = MaterialTheme.colorScheme.primary,
            )
        }
    }
}
