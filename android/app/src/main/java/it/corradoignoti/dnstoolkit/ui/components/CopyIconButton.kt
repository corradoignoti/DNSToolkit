package it.corradoignoti.dnstoolkit.ui.components

import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.ContentCopy
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.IconButtonDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import it.corradoignoti.dnstoolkit.util.copyToClipboard

/** Icon button copying [text] to the clipboard; [label] is both the clip label and the accessibility name. */
@Composable
fun CopyIconButton(
    text: String,
    label: String,
    modifier: Modifier = Modifier,
    tint: Color = MaterialTheme.colorScheme.onSurfaceVariant,
) {
    val context = LocalContext.current
    IconButton(
        onClick = { copyToClipboard(context, label, text) },
        colors = IconButtonDefaults.iconButtonColors(contentColor = tint),
        modifier = modifier,
    ) {
        Icon(Icons.Outlined.ContentCopy, contentDescription = label)
    }
}
