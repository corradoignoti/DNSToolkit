package it.corradoignoti.dnstoolkit.dns

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.selection.SelectionContainer
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Check
import androidx.compose.material.icons.outlined.Search
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FilterChipDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.rememberVectorPainter
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import it.corradoignoti.dnstoolkit.R
import it.corradoignoti.dnstoolkit.ui.LookupState
import it.corradoignoti.dnstoolkit.ui.components.AppCard
import it.corradoignoti.dnstoolkit.ui.components.CopyIconButton
import it.corradoignoti.dnstoolkit.ui.components.ErrorCard
import it.corradoignoti.dnstoolkit.ui.components.FieldActionButton
import it.corradoignoti.dnstoolkit.ui.components.SearchField
import it.corradoignoti.dnstoolkit.ui.components.TagLabel
import it.corradoignoti.dnstoolkit.ui.theme.mono

@Composable
fun DnsScreen(modifier: Modifier = Modifier, viewModel: DnsViewModel = viewModel()) {
    var host by rememberSaveable { mutableStateOf("") }
    var recordType by rememberSaveable { mutableStateOf(DnsRecordType.A) }
    val state by viewModel.state.collectAsStateWithLifecycle()
    val focusManager = LocalFocusManager.current

    fun lookup() {
        if (host.isBlank()) return
        focusManager.clearFocus()
        viewModel.lookup(host, recordType)
    }

    Column(
        modifier = modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 20.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp),
    ) {
        SearchField(
            value = host,
            onValueChange = { host = it },
            label = stringResource(R.string.dns_hostname_label),
            leadingIcon = painterResource(R.drawable.ic_globe),
            onSubmit = ::lookup,
            onClear = {
                host = ""
                viewModel.clear()
            },
        ) {
            FieldActionButton(
                icon = rememberVectorPainter(Icons.Outlined.Search),
                contentDescription = stringResource(R.string.action_lookup),
                onClick = ::lookup,
                enabled = host.isNotBlank(),
            )
        }

        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            DnsRecordType.entries.forEach { type ->
                val selected = type == recordType
                FilterChip(
                    selected = selected,
                    onClick = {
                        recordType = type
                        // Re-run the last lookup with the new type, as the chips act as a filter.
                        if (state !is LookupState.Idle) lookup()
                    },
                    label = { Text(type.name, maxLines = 1) },
                    leadingIcon = if (selected) {
                        { Icon(Icons.Outlined.Check, contentDescription = null, modifier = Modifier.size(FilterChipDefaults.IconSize)) }
                    } else {
                        null
                    },
                    shape = MaterialTheme.shapes.small,
                    colors = FilterChipDefaults.filterChipColors(
                        selectedContainerColor = MaterialTheme.colorScheme.primaryContainer,
                        selectedLabelColor = MaterialTheme.colorScheme.onPrimaryContainer,
                        selectedLeadingIconColor = MaterialTheme.colorScheme.onPrimaryContainer,
                    ),
                )
            }
        }

        when (val current = state) {
            LookupState.Idle -> Unit
            LookupState.Loading -> LinearProgressIndicator(Modifier.fillMaxWidth())
            is LookupState.Failure -> ErrorCard(stringResource(R.string.error_with_message, current.message.orEmpty()))
            is LookupState.Success -> DnsResults(current.value)
        }
    }
}

@Composable
private fun DnsResults(records: List<DnsRecord>) {
    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.padding(top = 8.dp)) {
            Text(stringResource(R.string.results), style = MaterialTheme.typography.titleMedium)
            Spacer(Modifier.width(10.dp))
            Text(
                pluralStringResource(R.plurals.dns_records_count, records.size, records.size),
                style = MaterialTheme.typography.bodySmall.mono(),
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                modifier = Modifier.weight(1f),
            )
            if (records.isNotEmpty()) {
                CopyIconButton(
                    text = records.joinToString("\n") { "${it.name}\t${it.ttl}\t${it.type}\t${it.data}" },
                    label = stringResource(R.string.action_copy_results),
                    tint = MaterialTheme.colorScheme.primary,
                )
            }
        }
        if (records.isEmpty()) {
            AppCard { Text(stringResource(R.string.dns_no_records), style = MaterialTheme.typography.bodyLarge) }
        }
        records.forEach { RecordCard(it) }
    }
}

@Composable
private fun RecordCard(record: DnsRecord) {
    val colors = MaterialTheme.colorScheme
    // Aliases stand out in orange; the records actually asked for use the brand blue.
    val (container, content) = if (record.type == "CNAME") {
        colors.tertiaryContainer to colors.onTertiaryContainer
    } else {
        colors.primary to colors.onPrimary
    }
    AppCard(contentPadding = PaddingValues(start = 16.dp, end = 4.dp, top = 12.dp, bottom = 12.dp), shape = MaterialTheme.shapes.medium) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            TagLabel(
                text = record.type,
                containerColor = container,
                contentColor = content,
                monospace = true,
                shape = MaterialTheme.shapes.extraSmall,
                modifier = Modifier.width(64.dp),
            )
            Spacer(Modifier.width(12.dp))
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(3.dp)) {
                SelectionContainer {
                    Text(record.data, style = MaterialTheme.typography.bodyLarge.mono())
                }
                Text(
                    stringResource(R.string.dns_record_details, record.name, record.ttl),
                    style = MaterialTheme.typography.bodySmall,
                    color = colors.onSurfaceVariant,
                )
            }
            CopyIconButton(text = record.data, label = stringResource(R.string.dns_copy_value))
        }
    }
}
