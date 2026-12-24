package it.corradoignoti.dnstoolkit.network

import androidx.annotation.StringRes
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import it.corradoignoti.dnstoolkit.R
import it.corradoignoti.dnstoolkit.network.lan.LanScreen
import it.corradoignoti.dnstoolkit.network.myip.MyIpScreen
import it.corradoignoti.dnstoolkit.network.netmask.NetmaskScreen
import it.corradoignoti.dnstoolkit.ui.components.PillTabs

/** Tools grouped under the Network tab, in the same order as on iOS. */
enum class NetworkTool(@param:StringRes val labelRes: Int) {
    MyIp(R.string.network_tool_my_ip),
    Lan(R.string.network_tool_lan),
    Netmask(R.string.network_tool_netmask),
}

@Composable
fun NetworkScreen(modifier: Modifier = Modifier) {
    var selectedTool by rememberSaveable { mutableStateOf(NetworkTool.MyIp) }

    Column(modifier = modifier.fillMaxSize()) {
        PillTabs(
            options = NetworkTool.entries.map { stringResource(it.labelRes) },
            selectedIndex = selectedTool.ordinal,
            onSelect = { selectedTool = NetworkTool.entries[it] },
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 20.dp, vertical = 8.dp),
        )

        val contentModifier = Modifier.weight(1f)
        when (selectedTool) {
            NetworkTool.MyIp -> MyIpScreen(contentModifier)
            NetworkTool.Lan -> LanScreen(contentModifier)
            NetworkTool.Netmask -> NetmaskScreen(contentModifier)
        }
    }
}
