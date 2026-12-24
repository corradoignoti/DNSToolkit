package it.corradoignoti.dnstoolkit.dns

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.ContentCopy
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.SegmentedButton
import androidx.compose.material3.SegmentedButtonDefaults
import androidx.compose.material3.SingleChoiceSegmentedButtonRow
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import it.corradoignoti.dnstoolkit.R
import it.corradoignoti.dnstoolkit.ui.LookupState
import it.corradoignoti.dnstoolkit.ui.components.ErrorCard
import it.corradoignoti.dnstoolkit.ui.components.QueryTextField
import it.corradoignoti.dnstoolkit.ui.components.ResultRow
import it.corradoignoti.dnstoolkit.util.copyToClipboard

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun DnsScreen(modifier: Modifier = Modifier, viewModel: DnsViewModel = viewModel()) {
    var host by rememberSaveable { mutableStateOf("") }
    var recordType by rememberSaveable { mutableStateOf(DnsRecordType.A) }
    val state by viewModel.state.collectAsStateWithLifecycle()
    val focusManager = LocalFocusManager.current

    fun lookup() {
        focusManager.clearFocus()
        viewModel.lookup(host, recordType)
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
            label = stringResource(R.string.dns_hostname_label),
            onSearch = ::lookup,
            onClear = {
                host = ""
                viewModel.clear()
            },
        )

        Text(
            stringResource(R.string.dns_record_type),
            style = MaterialTheme.typography.labelLarge,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
        )
        SingleChoiceSegmentedButtonRow(modifier = Modifier.fillMaxWidth()) {
            DnsRecordType.entries.forEachIndexed { index, type ->
                SegmentedButton(
                    selected = type == recordType,
                    onClick = { recordType = type },
                    shape = SegmentedButtonDefaults.itemShape(index, DnsRecordType.entries.size),
                    icon = {},
                ) {
                    Text(type.name, maxLines = 1)
                }
            }
        }

        Button(onClick = ::lookup, enabled = host.isNotBlank(), modifier = Modifier.fillMaxWidth()) {
            Text(stringResource(R.string.action_lookup))
        }

        when (val current = state) {
            LookupState.Idle -> Unit
            LookupState.Loading -> LinearProgressIndicator(Modifier.fillMaxWidth())
            is LookupState.Failure -> ErrorCard(stringResource(R.string.error_with_message, current.message.orEmpty()))
            is LookupState.Success -> DnsResultCard(current.value)
        }
    }
}

@Composable
private fun DnsResultCard(records: List<DnsRecord>) {
    val context = LocalContext.current
    Card(modifier = Modifier.fillMaxWidth()) {
        Column(modifier = Modifier.padding(16.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(
                    stringResource(R.string.results),
                    style = MaterialTheme.typography.titleMedium,
                    modifier = Modifier.weight(1f),
                )
                if (records.isNotEmpty()) {
                    val copyLabel = stringResource(R.string.action_copy_results)
                    IconButton(onClick = {
                        val text = records.joinToString("\n") { "${it.name}\t${it.ttl}\t${it.type}\t${it.data}" }
                        copyToClipboard(context, copyLabel, text)
                    }) {
                        Icon(Icons.Outlined.ContentCopy, contentDescription = copyLabel)
                    }
                }
            }
            if (records.isEmpty()) {
                Text(
                    stringResource(R.string.dns_no_records),
                    style = MaterialTheme.typography.bodyLarge,
                    modifier = Modifier.padding(top = 8.dp),
                )
            }
            records.forEach { record ->
                ResultRow(
                    label = stringResource(R.string.dns_record_label, record.name, record.type, record.ttl),
                    value = record.data,
                )
            }
        }
    }
}
