package it.corradoignoti.dnstoolkit.whois

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.foundation.background
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.selection.SelectionContainer
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.outlined.ArrowForward
import androidx.compose.material.icons.outlined.ExpandLess
import androidx.compose.material.icons.outlined.ExpandMore
import androidx.compose.material.icons.outlined.Search
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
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
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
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
import it.corradoignoti.dnstoolkit.ui.theme.LocalExtendedColors
import it.corradoignoti.dnstoolkit.ui.theme.mono

@Composable
fun WhoisScreen(modifier: Modifier = Modifier, viewModel: WhoisViewModel = viewModel()) {
    var query by rememberSaveable { mutableStateOf("") }
    val state by viewModel.state.collectAsStateWithLifecycle()
    val focusManager = LocalFocusManager.current

    fun lookup() {
        if (query.isBlank()) return
        focusManager.clearFocus()
        viewModel.lookup(query)
    }

    Column(
        modifier = modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 20.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp),
    ) {
        SearchField(
            value = query,
            onValueChange = { query = it },
            label = stringResource(R.string.whois_query_label),
            leadingIcon = rememberVectorPainter(Icons.Outlined.Search),
            onSubmit = ::lookup,
            onClear = {
                query = ""
                viewModel.clear()
            },
        ) {
            FieldActionButton(
                icon = rememberVectorPainter(Icons.AutoMirrored.Outlined.ArrowForward),
                contentDescription = stringResource(R.string.whois_lookup),
                onClick = ::lookup,
                enabled = query.isNotBlank(),
            )
        }

        when (val current = state) {
            LookupState.Idle -> Unit
            LookupState.Loading -> LinearProgressIndicator(Modifier.fillMaxWidth())
            is LookupState.Failure -> ErrorCard(stringResource(R.string.error_with_message, current.message.orEmpty()))
            is LookupState.Success -> WhoisResultContent(current.value)
        }
    }
}

@Composable
private fun WhoisResultContent(result: WhoisResult) {
    Column(verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(
                stringResource(R.string.whois_server),
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
            Spacer(Modifier.width(8.dp))
            TagLabel(
                text = result.response.server,
                containerColor = MaterialTheme.colorScheme.surfaceContainerHigh,
                contentColor = MaterialTheme.colorScheme.onSurfaceVariant,
                monospace = true,
                shape = MaterialTheme.shapes.extraSmall,
            )
        }
        SummaryCard(result)
        RawResponseCard(result.response.text.trim(), startExpanded = result.summary.isEmpty)
    }
}

@Composable
private fun SummaryCard(result: WhoisResult) {
    AppCard {
        Text(
            result.query,
            style = MaterialTheme.typography.titleLarge.mono(),
            modifier = Modifier
                .padding(bottom = 12.dp)
                .semantics { heading() },
        )
        HorizontalDivider(color = MaterialTheme.colorScheme.outlineVariant)
        if (result.summary.isEmpty) {
            Text(
                stringResource(R.string.whois_no_summary),
                style = MaterialTheme.typography.bodyMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                modifier = Modifier.padding(top = 12.dp),
            )
            return@AppCard
        }
        // Dates and the country are short: they go two per row, the rest take the full width.
        val short = setOf(WhoisField.Country, WhoisField.Created, WhoisField.Updated, WhoisField.Expires)
        val fields = result.summary.fields.entries.toList()
        Column(Modifier.padding(top = 14.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
            fields.filter { it.key !in short }.forEach { (field, value) -> SummaryField(field, value) }
            fields.filter { it.key in short }.chunked(2).forEach { pair ->
                Row(horizontalArrangement = Arrangement.spacedBy(16.dp)) {
                    pair.forEach { (field, value) -> SummaryField(field, value, Modifier.weight(1f)) }
                    if (pair.size == 1) Spacer(Modifier.weight(1f))
                }
            }
        }
    }
}

@Composable
private fun SummaryField(field: WhoisField, value: String, modifier: Modifier = Modifier) {
    val technical = field != WhoisField.Registrar && field != WhoisField.Organization
    Column(modifier, verticalArrangement = Arrangement.spacedBy(2.dp)) {
        Text(stringResource(field.labelRes), style = MaterialTheme.typography.labelMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
        SelectionContainer {
            Text(
                value,
                style = if (technical) MaterialTheme.typography.bodyMedium.mono() else MaterialTheme.typography.bodyLarge,
            )
        }
    }
}

@Composable
private fun RawResponseCard(text: String, startExpanded: Boolean) {
    var expanded by rememberSaveable(text) { mutableStateOf(startExpanded) }
    val code = LocalExtendedColors.current
    AppCard(contentPadding = PaddingValues(0.dp)) {
        Row(
            verticalAlignment = Alignment.CenterVertically,
            modifier = Modifier
                .fillMaxWidth()
                .heightIn(min = 52.dp)
                .padding(start = 18.dp, end = 4.dp),
        ) {
            Text(stringResource(R.string.whois_raw_response), style = MaterialTheme.typography.titleSmall, modifier = Modifier.weight(1f))
            CopyIconButton(text = text, label = stringResource(R.string.whois_copy_response), tint = MaterialTheme.colorScheme.primary)
            IconButton(onClick = { expanded = !expanded }) {
                Icon(
                    if (expanded) Icons.Outlined.ExpandLess else Icons.Outlined.ExpandMore,
                    contentDescription = stringResource(R.string.whois_raw_response),
                )
            }
        }
        AnimatedVisibility(expanded) {
            SelectionContainer {
                Text(
                    text,
                    style = MaterialTheme.typography.bodySmall.mono(),
                    color = code.onCode,
                    softWrap = false,
                    modifier = Modifier
                        .fillMaxWidth()
                        .background(code.codeBackground)
                        .horizontalScroll(rememberScrollState())
                        .padding(18.dp),
                )
            }
        }
    }
}

private val WhoisField.labelRes: Int
    get() = when (this) {
        WhoisField.Registrar -> R.string.whois_field_registrar
        WhoisField.Organization -> R.string.whois_field_organization
        WhoisField.NetRange -> R.string.whois_field_net_range
        WhoisField.Country -> R.string.whois_field_country
        WhoisField.Created -> R.string.whois_field_created
        WhoisField.Updated -> R.string.whois_field_updated
        WhoisField.Expires -> R.string.whois_field_expires
        WhoisField.NameServers -> R.string.whois_field_name_servers
    }
