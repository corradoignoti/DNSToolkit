package it.corradoignoti.dnstoolkit.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Add
import androidx.compose.material.icons.outlined.Remove
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import it.corradoignoti.dnstoolkit.ui.theme.mono

/**
 * Minus/value/plus stepper on a pill track. [label] names the value for accessibility
 * and is shown under the number when [showLabel] is true.
 */
@Composable
fun PillStepper(
    value: Int,
    range: IntRange,
    onValueChange: (Int) -> Unit,
    label: String,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    valueText: String = value.toString(),
    showLabel: Boolean = true,
) {
    val colors = MaterialTheme.colorScheme
    Row(
        verticalAlignment = Alignment.CenterVertically,
        modifier = modifier
            .clip(CircleShape)
            .background(colors.surfaceContainerHigh)
            .padding(4.dp),
    ) {
        IconButton(onClick = { onValueChange(value - 1) }, enabled = enabled && value > range.first) {
            Icon(Icons.Outlined.Remove, contentDescription = "$label −")
        }
        Column(
            horizontalAlignment = Alignment.CenterHorizontally,
            modifier = Modifier
                .weight(1f, fill = false)
                .widthIn(min = 40.dp),
        ) {
            Text(
                valueText,
                style = MaterialTheme.typography.titleMedium.mono(),
                textAlign = TextAlign.Center,
                color = if (enabled) colors.onSurface else colors.onSurfaceVariant,
            )
            if (showLabel) {
                Text(label, style = MaterialTheme.typography.labelSmall, color = colors.onSurfaceVariant, maxLines = 1)
            }
        }
        IconButton(onClick = { onValueChange(value + 1) }, enabled = enabled && value < range.last) {
            Icon(Icons.Outlined.Add, contentDescription = "$label +")
        }
    }
}
