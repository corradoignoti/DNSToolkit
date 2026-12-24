package it.corradoignoti.dnstoolkit.whois

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.selection.SelectionContainer
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import it.corradoignoti.dnstoolkit.R
import it.corradoignoti.dnstoolkit.ui.LookupState
import it.corradoignoti.dnstoolkit.ui.components.ErrorCard
import it.corradoignoti.dnstoolkit.ui.components.QueryTextField

@Composable
fun WhoisScreen(modifier: Modifier = Modifier, viewModel: WhoisViewModel = viewModel()) {
    var query by rememberSaveable { mutableStateOf("") }
    val state by viewModel.state.collectAsStateWithLifecycle()
    val focusManager = LocalFocusManager.current

    fun lookup() {
        focusManager.clearFocus()
        viewModel.lookup(query)
    }

    Column(
        modifier = modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp),
    ) {
        QueryTextField(
            value = query,
            onValueChange = { query = it },
            label = stringResource(R.string.whois_query_label),
            onSearch = ::lookup,
            onClear = {
                query = ""
                viewModel.clear()
            },
        )

        Button(onClick = ::lookup, enabled = query.isNotBlank(), modifier = Modifier.fillMaxWidth()) {
            Text(stringResource(R.string.whois_lookup))
        }

        when (val current = state) {
            LookupState.Idle -> Unit
            LookupState.Loading -> LinearProgressIndicator(Modifier.fillMaxWidth())
            is LookupState.Failure -> ErrorCard(stringResource(R.string.error_with_message, current.message.orEmpty()))
            is LookupState.Success -> Card(modifier = Modifier.fillMaxWidth()) {
                // Raw response, as on iOS.
                SelectionContainer {
                    Text(
                        text = current.value.trim(),
                        style = MaterialTheme.typography.bodySmall.copy(fontFamily = FontFamily.Monospace),
                        modifier = Modifier.padding(16.dp),
                    )
                }
            }
        }
    }
}
