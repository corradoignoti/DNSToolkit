package it.corradoignoti.dnstoolkit.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.unit.dp
import it.corradoignoti.dnstoolkit.ui.theme.mono

/** Small non-interactive badge (record type, status, interface state), optionally with a leading dot. */
@Composable
fun TagLabel(
    text: String,
    containerColor: Color,
    contentColor: Color,
    modifier: Modifier = Modifier,
    monospace: Boolean = false,
    dotColor: Color? = null,
    shape: Shape = CircleShape,
) {
    Row(
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(6.dp, Alignment.CenterHorizontally),
        modifier = modifier
            .heightIn(min = 26.dp)
            .background(containerColor, shape)
            .padding(horizontal = 10.dp, vertical = 4.dp),
    ) {
        if (dotColor != null) Box(Modifier.size(7.dp).background(dotColor, CircleShape))
        val style = MaterialTheme.typography.labelMedium
        Text(text, style = if (monospace) style.mono() else style, color = contentColor, maxLines = 1)
    }
}
