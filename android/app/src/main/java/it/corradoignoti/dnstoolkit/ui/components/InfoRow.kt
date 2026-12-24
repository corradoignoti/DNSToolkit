package it.corradoignoti.dnstoolkit.ui.components

import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.text.selection.SelectionContainer
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import it.corradoignoti.dnstoolkit.ui.theme.mono

/** Label on the left, selectable value on the right: a row of a key/value list inside a card. */
@Composable
fun InfoRow(label: String, value: String, modifier: Modifier = Modifier, monospace: Boolean = true) {
    Row(
        verticalAlignment = Alignment.CenterVertically,
        modifier = modifier
            .heightIn(min = 48.dp)
            .padding(vertical = 8.dp),
    ) {
        Text(label, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
        Spacer(Modifier.width(16.dp))
        SelectionContainer(Modifier.weight(1f)) {
            Text(
                value,
                style = if (monospace) MaterialTheme.typography.bodyMedium.mono() else MaterialTheme.typography.bodyMedium,
                textAlign = TextAlign.End,
            )
        }
    }
}
