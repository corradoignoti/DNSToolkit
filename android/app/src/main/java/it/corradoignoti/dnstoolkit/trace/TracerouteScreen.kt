package it.corradoignoti.dnstoolkit.trace

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.IntrinsicSize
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
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.text.selection.SelectionContainer
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material.icons.filled.Stop
import androidx.compose.material.icons.outlined.Check
import androidx.compose.material.icons.outlined.Info
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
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
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.graphics.vector.rememberVectorPainter
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import it.corradoignoti.dnstoolkit.R
import it.corradoignoti.dnstoolkit.ping.formatMs
import it.corradoignoti.dnstoolkit.ui.components.AppCard
import it.corradoignoti.dnstoolkit.ui.components.ErrorCard
import it.corradoignoti.dnstoolkit.ui.components.FieldActionTextButton
import it.corradoignoti.dnstoolkit.ui.components.PillStepper
import it.corradoignoti.dnstoolkit.ui.components.SearchField
import it.corradoignoti.dnstoolkit.ui.components.TagLabel
import it.corradoignoti.dnstoolkit.ui.theme.BrandOrange
import it.corradoignoti.dnstoolkit.ui.theme.mono
import java.util.Locale

/** Vertical position of a hop's node in its row, so the line joins the node centers. */
private val NodeCenterY = 22.dp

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
            .padding(horizontal = 20.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        if (!supported) ErrorCard(stringResource(R.string.trace_requires_android_12))

        SearchField(
            value = host,
            onValueChange = { host = it },
            label = stringResource(R.string.host_or_ip_label),
            leadingIcon = painterResource(R.drawable.ic_tab_trace),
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

        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            PillStepper(
                value = maxHops,
                range = 1..64,
                onValueChange = { maxHops = it },
                label = stringResource(R.string.trace_max_hops),
                enabled = !state.isRunning,
                modifier = Modifier.weight(1f),
            )
            PillStepper(
                value = probesPerHop,
                range = 1..5,
                onValueChange = { probesPerHop = it },
                label = stringResource(R.string.trace_probes_per_hop),
                enabled = !state.isRunning,
                modifier = Modifier.weight(1f),
            )
        }

        TraceStatusBanner(state)

        if (state.isRunning) {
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

        if (state.hops.isNotEmpty()) RouteCard(state.hops)
    }
}

/** Outcome banner: tonal blue while tracing or when the destination is reached, neutral otherwise. */
@Composable
private fun TraceStatusBanner(state: TraceUiState) {
    val colors = MaterialTheme.colorScheme
    val status = state.status
    when (status) {
        TraceStatus.Idle -> return
        is TraceStatus.HostNotFound -> return ErrorCard(stringResource(R.string.status_host_not_found, status.host))
        is TraceStatus.Failed -> return ErrorCard(stringResource(R.string.error_with_message, status.message.orEmpty()))
        else -> Unit
    }
    val title = when (status) {
        is TraceStatus.Resolving -> stringResource(R.string.status_resolving, status.host)
        is TraceStatus.Tracing -> stringResource(R.string.trace_status_tracing, status.address, status.maxHops)
        is TraceStatus.Reached -> stringResource(R.string.trace_status_reached, status.address)
        TraceStatus.NotReached -> stringResource(R.string.trace_status_not_reached)
        TraceStatus.NoResponse -> stringResource(R.string.trace_status_no_response)
        else -> stringResource(R.string.trace_status_aborted)
    }
    val positive = status is TraceStatus.Resolving || status is TraceStatus.Tracing || status is TraceStatus.Reached
    val subtitle = pluralStringResource(R.plurals.trace_hops, state.hops.size, state.hops.size)

    Surface(
        color = if (positive) colors.primaryContainer else colors.surfaceContainerHigh,
        contentColor = if (positive) colors.onPrimaryContainer else colors.onSurface,
        shape = MaterialTheme.shapes.medium,
    ) {
        Row(Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 12.dp), verticalAlignment = Alignment.CenterVertically) {
            Box(Modifier.size(32.dp), contentAlignment = Alignment.Center) {
                if (state.isRunning) {
                    CircularProgressIndicator(Modifier.size(24.dp), strokeWidth = 3.dp)
                } else {
                    StatusIcon(
                        if (status is TraceStatus.Reached) Icons.Outlined.Check else Icons.Outlined.Info,
                        if (positive) colors.primary else colors.secondary,
                        if (positive) colors.onPrimary else colors.surface,
                    )
                }
            }
            Spacer(Modifier.width(12.dp))
            Column {
                Text(title, style = MaterialTheme.typography.titleSmall)
                Text(subtitle, style = MaterialTheme.typography.bodySmall)
            }
        }
    }
}

@Composable
private fun StatusIcon(icon: ImageVector, container: Color, content: Color) {
    Box(Modifier.size(32.dp).background(container, CircleShape), contentAlignment = Alignment.Center) {
        Icon(icon, contentDescription = null, tint = content, modifier = Modifier.size(18.dp))
    }
}

/** The route as a vertical timeline: one node per hop, joined by a line. */
@Composable
private fun RouteCard(hops: List<TraceHop>) {
    val maxAvg = hops.mapNotNull { it.averageMs }.maxOrNull()?.coerceAtLeast(1.0) ?: 1.0
    AppCard(contentPadding = PaddingValues(start = 8.dp, end = 16.dp, top = 12.dp, bottom = 12.dp)) {
        hops.forEachIndexed { index, hop ->
            HopRow(hop, isFirst = index == 0, isLast = index == hops.lastIndex, maxAvg = maxAvg)
        }
    }
}

@Composable
private fun HopRow(hop: TraceHop, isFirst: Boolean, isLast: Boolean, maxAvg: Double) {
    val colors = MaterialTheme.colorScheme
    val lineColor = colors.primary.copy(alpha = 0.25f)
    Row(Modifier.height(IntrinsicSize.Min)) {
        // Timeline column: the line segment plus this hop's node.
        Box(
            Modifier
                .width(28.dp)
                .fillMaxHeight()
                .drawBehind {
                    val x = size.width / 2
                    val nodeY = NodeCenterY.toPx()
                    val top = if (isFirst) nodeY else 0f
                    val bottom = if (isLast) nodeY else size.height
                    if (bottom > top) drawLine(lineColor, Offset(x, top), Offset(x, bottom), strokeWidth = 2.dp.toPx())
                },
        ) {
            HopNode(hop, Modifier.align(Alignment.TopCenter).padding(top = NodeCenterY - nodeSize(hop) / 2))
        }
        Text(
            hop.ttl.toString(),
            style = MaterialTheme.typography.labelMedium.mono(),
            color = colors.onSurfaceVariant,
            textAlign = TextAlign.End,
            modifier = Modifier
                .widthIn(min = 20.dp)
                .padding(top = 13.dp),
        )
        Spacer(Modifier.width(10.dp))
        Column(Modifier.weight(1f).padding(vertical = 10.dp), verticalArrangement = Arrangement.spacedBy(3.dp)) {
            if (hop.ipAddress == null) {
                Text(stringResource(R.string.trace_no_reply), style = MaterialTheme.typography.bodyLarge, color = colors.onSurfaceVariant)
                Text("* * *", style = MaterialTheme.typography.bodySmall.mono(), color = colors.onSurfaceVariant)
            } else {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    SelectionContainer(Modifier.weight(1f, fill = false)) {
                        Text(hop.hostname ?: hop.ipAddress, style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.Medium)
                    }
                    if (hop.reachedDestination) {
                        Spacer(Modifier.width(8.dp))
                        TagLabel(
                            stringResource(R.string.trace_destination),
                            containerColor = colors.tertiaryContainer,
                            contentColor = colors.onTertiaryContainer,
                        )
                    }
                }
                val probes = hop.rttsMs.joinToString(" / ") { rtt -> rtt?.let { String.format(Locale.ROOT, "%.0f", it) } ?: "*" }
                Text(
                    if (hop.hostname != null) "${hop.ipAddress} · $probes" else probes,
                    style = MaterialTheme.typography.bodySmall.mono(),
                    color = colors.onSurfaceVariant,
                )
                hop.averageMs?.let { avg ->
                    Box(Modifier.fillMaxWidth().height(4.dp).background(colors.surfaceContainerHigh, CircleShape)) {
                        Box(
                            Modifier
                                .fillMaxWidth((avg / maxAvg).toFloat().coerceIn(0.05f, 1f))
                                .fillMaxHeight()
                                .background(if (hop.reachedDestination) BrandOrange else colors.primary.copy(alpha = 0.55f), CircleShape),
                        )
                    }
                }
            }
        }
        Text(
            hop.averageMs?.let(::formatMs) ?: "–",
            style = MaterialTheme.typography.bodyLarge.mono(FontWeight.SemiBold),
            color = if (hop.averageMs == null) colors.onSurfaceVariant else colors.onSurface,
            textAlign = TextAlign.End,
            modifier = Modifier
                .widthIn(min = 56.dp)
                .padding(top = 10.dp),
        )
    }
}

private fun nodeSize(hop: TraceHop): Dp = if (hop.reachedDestination) 20.dp else 12.dp

@Composable
private fun HopNode(hop: TraceHop, modifier: Modifier = Modifier) {
    val colors = MaterialTheme.colorScheme
    val outline = colors.outline
    Canvas(modifier.size(nodeSize(hop))) {
        val radius = size.minDimension / 2
        when {
            hop.reachedDestination -> {
                drawCircle(colors.tertiaryContainer, radius)
                drawCircle(BrandOrange, radius * 0.65f)
            }
            hop.ipAddress == null -> drawCircle(
                outline,
                radius - 1.dp.toPx(),
                style = Stroke(width = 2.dp.toPx(), pathEffect = PathEffect.dashPathEffect(floatArrayOf(3f, 3f))),
            )
            else -> drawCircle(colors.primary, radius)
        }
    }
}

/** Mean of the answered probes, or null when every probe timed out. */
private val TraceHop.averageMs: Double?
    get() = rttsMs.filterNotNull().takeIf { it.isNotEmpty() }?.average()
