package it.corradoignoti.dnstoolkit.network

import androidx.annotation.StringRes
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.SegmentedButton
import androidx.compose.material3.SegmentedButtonDefaults
import androidx.compose.material3.SingleChoiceSegmentedButtonRow
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import it.corradoignoti.dnstoolkit.PlaceholderScreen
import it.corradoignoti.dnstoolkit.R
import it.corradoignoti.dnstoolkit.network.lan.LanScreen
import it.corradoignoti.dnstoolkit.network.netmask.NetmaskScreen

/** Tools grouped under the Network tab, in the same order as on iOS. */
enum class NetworkTool(@param:StringRes val labelRes: Int) {
    MyIp(R.string.network_tool_my_ip),
    Lan(R.string.network_tool_lan),
    Netmask(R.string.network_tool_netmask),
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun NetworkScreen(modifier: Modifier = Modifier) {
    var selectedTool by rememberSaveable { mutableStateOf(NetworkTool.MyIp) }

    Column(modifier = modifier.fillMaxSize()) {
        SingleChoiceSegmentedButtonRow(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 16.dp, vertical = 8.dp),
        ) {
            NetworkTool.entries.forEachIndexed { index, tool ->
                SegmentedButton(
                    selected = tool == selectedTool,
                    onClick = { selectedTool = tool },
                    shape = SegmentedButtonDefaults.itemShape(index = index, count = NetworkTool.entries.size),
                ) {
                    Text(stringResource(tool.labelRes))
                }
            }
        }

        val contentModifier = Modifier.weight(1f)
        when (selectedTool) {
            // TODO: My IP is ported in a later step.
            NetworkTool.MyIp -> PlaceholderScreen(contentModifier)
            NetworkTool.Lan -> LanScreen(contentModifier)
            NetworkTool.Netmask -> NetmaskScreen(contentModifier)
        }
    }
}
