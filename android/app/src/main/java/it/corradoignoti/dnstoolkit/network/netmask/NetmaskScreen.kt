package it.corradoignoti.dnstoolkit.network.netmask

import androidx.annotation.StringRes
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.selection.SelectionContainer
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Lan
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.rememberVectorPainter
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import it.corradoignoti.dnstoolkit.R
import it.corradoignoti.dnstoolkit.ui.components.AppCard
import it.corradoignoti.dnstoolkit.ui.components.ErrorCard
import it.corradoignoti.dnstoolkit.ui.components.PillStepper
import it.corradoignoti.dnstoolkit.ui.components.SearchField
import it.corradoignoti.dnstoolkit.ui.components.TagLabel
import it.corradoignoti.dnstoolkit.ui.theme.BrandOrange
import it.corradoignoti.dnstoolkit.ui.theme.mono

/**
 * Live subnet calculator: an IP plus the prefix stepper, or a full "IP/prefix", "IP/netmask"
 * or "IP netmask" typed in the field (then the stepper rewrites the mask part).
 */
@Composable
fun NetmaskScreen(modifier: Modifier = Modifier) {
    var input by rememberSaveable { mutableStateOf("") }
    var prefix by rememberSaveable { mutableIntStateOf(24) }
    val focusManager = LocalFocusManager.current

    val trimmed = input.trim()
    val ipPart = trimmed.split('/', ' ', '\t').first()
    val hasMask = trimmed.length > ipPart.length
    val outcome: Result<NetmaskResult>? = remember(trimmed, prefix) {
        if (trimmed.isEmpty()) null else runCatching { NetmaskCalculator.calculate(if (hasMask) trimmed else "$trimmed/$prefix") }
    }
    val result = outcome?.getOrNull()

    Column(
        modifier = modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 20.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp), verticalAlignment = Alignment.CenterVertically) {
            SearchField(
                value = input,
                onValueChange = { input = it },
                label = stringResource(R.string.netmask_input_label),
                leadingIcon = rememberVectorPainter(Icons.Outlined.Lan),
                onSubmit = { focusManager.clearFocus() },
                keyboardType = KeyboardType.Ascii,
                imeAction = ImeAction.Done,
                onClear = { input = "" },
                modifier = Modifier.weight(1f),
            )
            PillStepper(
                value = result?.prefixLength ?: prefix,
                range = 0..32,
                onValueChange = { newPrefix ->
                    prefix = newPrefix
                    // A typed mask would override the stepper: rewrite it as the new prefix.
                    if (hasMask) input = "$ipPart/$newPrefix"
                },
                label = stringResource(R.string.netmask_prefix_length),
                valueText = "/${result?.prefixLength ?: prefix}",
                showLabel = false,
            )
        }
        Text(
            stringResource(R.string.netmask_supported_formats),
            style = MaterialTheme.typography.bodySmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            modifier = Modifier.padding(horizontal = 4.dp),
        )

        outcome?.onFailure { error ->
            val messageRes = (error as? NetmaskException)?.error?.messageRes ?: R.string.netmask_error_format
            ErrorCard(stringResource(messageRes))
        }
        result?.let {
            BitsCard(it.prefixLength)
            ResultCard(it)
        }
    }
}

/** The 32 address bits, in four octets: network bits in blue, host bits in orange. */
@Composable
private fun BitsCard(prefix: Int) {
    val colors = MaterialTheme.colorScheme
    val description = pluralStringResource(R.plurals.netmask_network_bits_description, prefix, prefix) + ", " +
        pluralStringResource(R.plurals.netmask_host_bits_description, 32 - prefix, 32 - prefix)
    AppCard {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(stringResource(R.string.netmask_bits_title), style = MaterialTheme.typography.titleSmall, modifier = Modifier.weight(1f))
            Text(
                (0 until 4).joinToString(".") { octet -> (0 until 8).joinToString("") { bit -> if (octet * 8 + bit < prefix) "1" else "0" } },
                style = MaterialTheme.typography.labelSmall.mono(),
                color = colors.onSurfaceVariant,
                maxLines = 1,
            )
        }
        Row(
            horizontalArrangement = Arrangement.spacedBy(6.dp),
            modifier = Modifier
                .padding(vertical = 12.dp)
                .clearAndSetSemantics { contentDescription = description },
        ) {
            repeat(4) { octet ->
                Row(Modifier.weight(1f), horizontalArrangement = Arrangement.spacedBy(2.dp)) {
                    repeat(8) { bit ->
                        val network = octet * 8 + bit < prefix
                        Box(
                            Modifier
                                .weight(1f)
                                .height(26.dp)
                                .background(if (network) colors.primary else BrandOrange, MaterialTheme.shapes.extraSmall),
                        )
                    }
                }
            }
        }
        Row(horizontalArrangement = Arrangement.spacedBy(16.dp)) {
            Legend(colors.primary, pluralStringResource(R.plurals.netmask_network_bits, prefix, prefix))
            Legend(BrandOrange, pluralStringResource(R.plurals.netmask_host_bits, 32 - prefix, 32 - prefix))
        }
    }
}

@Composable
private fun Legend(color: Color, text: String) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        Box(Modifier.size(10.dp).background(color, MaterialTheme.shapes.extraSmall))
        Spacer(Modifier.width(6.dp))
        Text(text, style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
    }
}

@Composable
private fun ResultCard(result: NetmaskResult) {
    val colors = MaterialTheme.colorScheme
    AppCard {
        Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.padding(bottom = 14.dp)) {
            Column(Modifier.weight(1f)) {
                Text(stringResource(R.string.netmask_network), style = MaterialTheme.typography.labelMedium, color = colors.onSurfaceVariant)
                SelectionContainer {
                    Text(
                        "${result.networkAddress}/${result.prefixLength}",
                        style = MaterialTheme.typography.headlineSmall.mono(FontWeight.SemiBold),
                    )
                }
            }
            TagLabel(ipClassText(result), containerColor = colors.primaryContainer, contentColor = colors.onPrimaryContainer)
        }
        HorizontalDivider(color = colors.outlineVariant)
        val cells = listOf(
            R.string.netmask_subnet_mask to result.subnetMask,
            R.string.netmask_wildcard to result.wildcardMask,
            R.string.netmask_first_host to result.firstUsableHost,
            R.string.netmask_last_host to result.lastUsableHost,
            R.string.netmask_broadcast_address to result.broadcastAddress,
            R.string.netmask_usable_hosts to usableHostsText(result),
        )
        Column(Modifier.padding(top = 14.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
            cells.chunked(2).forEach { pair ->
                Row(horizontalArrangement = Arrangement.spacedBy(16.dp)) {
                    pair.forEach { (labelRes, value) -> ResultCell(labelRes, value, Modifier.weight(1f)) }
                }
            }
        }
    }
}

/** Host count, labelled for the /31 (RFC 3021) and /32 special cases. */
@Composable
private fun usableHostsText(result: NetmaskResult): String {
    val count = "%,d".format(result.usableHosts)
    return when (result.hostRangeKind) {
        HostRangeKind.SingleHost -> stringResource(R.string.netmask_range_single_host, count)
        HostRangeKind.PointToPoint -> stringResource(R.string.netmask_range_point_to_point, count)
        HostRangeKind.Normal -> count
    }
}

@Composable
private fun ResultCell(@StringRes labelRes: Int, value: String, modifier: Modifier = Modifier) {
    Column(modifier, verticalArrangement = Arrangement.spacedBy(2.dp)) {
        Text(stringResource(labelRes), style = MaterialTheme.typography.labelMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
        SelectionContainer {
            Text(value, style = MaterialTheme.typography.bodyLarge.mono())
        }
    }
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
