package it.corradoignoti.dnstoolkit.network.netmask

import androidx.annotation.StringRes
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Clear
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import it.corradoignoti.dnstoolkit.R
import it.corradoignoti.dnstoolkit.ui.components.ResultRow

@Composable
fun NetmaskScreen(modifier: Modifier = Modifier) {
    var input by rememberSaveable { mutableStateOf("") }
    // The last submitted input; the result is derived from it so it survives configuration changes.
    var submittedInput by rememberSaveable { mutableStateOf<String?>(null) }
    val focusManager = LocalFocusManager.current

    val outcome: Result<NetmaskResult>? = remember(submittedInput) {
        submittedInput?.let { runCatching { NetmaskCalculator.calculate(it) } }
    }

    fun calculate() {
        focusManager.clearFocus()
        submittedInput = input
    }

    Column(
        modifier = modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp),
    ) {
        OutlinedTextField(
            value = input,
            onValueChange = { input = it },
            modifier = Modifier.fillMaxWidth(),
            label = { Text(stringResource(R.string.netmask_input_label)) },
            placeholder = { Text(stringResource(R.string.netmask_input_placeholder)) },
            supportingText = { Text(stringResource(R.string.netmask_supported_formats)) },
            trailingIcon = {
                if (input.isNotEmpty()) {
                    IconButton(onClick = {
                        input = ""
                        submittedInput = null
                    }) {
                        Icon(Icons.Outlined.Clear, contentDescription = stringResource(R.string.action_clear))
                    }
                }
            },
            singleLine = true,
            keyboardOptions = KeyboardOptions(
                autoCorrectEnabled = false,
                keyboardType = KeyboardType.Ascii,
                imeAction = ImeAction.Done,
            ),
            keyboardActions = KeyboardActions(onDone = { if (input.isNotBlank()) calculate() }),
        )

        Button(
            onClick = ::calculate,
            enabled = input.isNotBlank(),
            modifier = Modifier.fillMaxWidth(),
        ) {
            Text(stringResource(R.string.netmask_calculate))
        }

        outcome?.onFailure { error ->
            val messageRes = (error as? NetmaskException)?.error?.messageRes ?: R.string.netmask_error_format
            Card(
                colors = CardDefaults.cardColors(
                    containerColor = MaterialTheme.colorScheme.errorContainer,
                    contentColor = MaterialTheme.colorScheme.onErrorContainer,
                ),
                modifier = Modifier.fillMaxWidth(),
            ) {
                Text(stringResource(messageRes), modifier = Modifier.padding(16.dp))
            }
        }

        outcome?.onSuccess { result -> NetmaskResultCard(result) }
    }
}

@Composable
private fun NetmaskResultCard(result: NetmaskResult) {
    Card(modifier = Modifier.fillMaxWidth()) {
        Column(modifier = Modifier.padding(16.dp)) {
            Text(
                text = stringResource(R.string.results),
                style = MaterialTheme.typography.titleMedium,
                modifier = Modifier.padding(bottom = 4.dp),
            )
            ResultRow(stringResource(R.string.netmask_network_address), result.networkAddress)
            ResultRow(stringResource(R.string.netmask_subnet_mask), result.subnetMask)
            result.providedMaskPrefix?.let {
                ResultRow(stringResource(R.string.netmask_cidr_from_mask), "/$it")
            }
            ResultRow(stringResource(R.string.netmask_broadcast_address), result.broadcastAddress)
            ResultRow(stringResource(R.string.netmask_usable_range), hostRangeText(result))
            ResultRow(stringResource(R.string.netmask_ip_class), ipClassText(result))
        }
    }
}

@Composable
private fun hostRangeText(result: NetmaskResult): String = when (result.hostRangeKind) {
    HostRangeKind.SingleHost -> stringResource(R.string.netmask_range_single_host, result.firstUsableHost)
    HostRangeKind.PointToPoint ->
        stringResource(R.string.netmask_range_point_to_point, result.firstUsableHost, result.lastUsableHost)
    HostRangeKind.Normal -> stringResource(R.string.netmask_range, result.firstUsableHost, result.lastUsableHost)
}

@Composable
private fun ipClassText(result: NetmaskResult): String {
    val classText = stringResource(
        when (result.ipClass) {
            IpClass.A -> R.string.ip_class_a
            IpClass.ALoopback -> R.string.ip_class_a_loopback
            IpClass.B -> R.string.ip_class_b
            IpClass.C -> R.string.ip_class_c
            IpClass.DMulticast -> R.string.ip_class_d
            IpClass.EExperimental -> R.string.ip_class_e
            IpClass.SpecialReserved -> R.string.ip_class_special
        },
    )
    return when (result.scope) {
        AddressScope.Private -> stringResource(R.string.ip_scope_private, classText)
        AddressScope.LinkLocal -> stringResource(R.string.ip_scope_link_local, classText)
        AddressScope.Public -> classText
    }
}

@get:StringRes
private val NetmaskError.messageRes: Int
    get() = when (this) {
        NetmaskError.InvalidFormat -> R.string.netmask_error_format
        NetmaskError.InvalidIpv4 -> R.string.netmask_error_ipv4
        NetmaskError.InvalidPrefix -> R.string.netmask_error_prefix
        NetmaskError.InvalidMask -> R.string.netmask_error_mask
    }
