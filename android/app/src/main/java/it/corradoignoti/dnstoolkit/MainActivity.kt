package it.corradoignoti.dnstoolkit

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.layout.consumeWindowInsets
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationBarItemDefaults
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.tooling.preview.Preview
import androidx.compose.ui.unit.dp
import it.corradoignoti.dnstoolkit.about.AboutSheet
import it.corradoignoti.dnstoolkit.dns.DnsScreen
import it.corradoignoti.dnstoolkit.network.NetworkScreen
import it.corradoignoti.dnstoolkit.ping.PingScreen
import it.corradoignoti.dnstoolkit.trace.TracerouteScreen
import it.corradoignoti.dnstoolkit.ui.components.ScreenHeader
import it.corradoignoti.dnstoolkit.ui.theme.DNSToolkitTheme
import it.corradoignoti.dnstoolkit.whois.WhoisScreen

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            DNSToolkitTheme {
                DNSToolkitApp()
            }
        }
    }
}

/** Root scaffold: page header with the About action and a bottom navigation bar with the five tabs. */
@Composable
fun DNSToolkitApp() {
    var selectedTab by rememberSaveable { mutableStateOf(AppTab.Dns) }
    var showAbout by rememberSaveable { mutableStateOf(false) }
    val colors = MaterialTheme.colorScheme

    Scaffold(
        containerColor = colors.background,
        topBar = {
            ScreenHeader(
                title = stringResource(selectedTab.titleRes),
                subtitle = stringResource(selectedTab.subtitleRes),
                aboutLabel = stringResource(R.string.action_about),
                onAbout = { showAbout = true },
            )
        },
        bottomBar = {
            NavigationBar(containerColor = colors.surfaceContainerLowest, tonalElevation = 0.dp) {
                AppTab.entries.forEach { tab ->
                    val selected = tab == selectedTab
                    NavigationBarItem(
                        selected = selected,
                        onClick = { selectedTab = tab },
                        icon = { Icon(painterResource(tab.iconRes), contentDescription = null) },
                        label = {
                            Text(
                                stringResource(tab.titleRes),
                                fontWeight = if (selected) FontWeight.Bold else FontWeight.Medium,
                            )
                        },
                        colors = NavigationBarItemDefaults.colors(
                            selectedIconColor = colors.onPrimaryContainer,
                            selectedTextColor = colors.onSurface,
                            indicatorColor = colors.primaryContainer,
                            unselectedIconColor = colors.onSurfaceVariant,
                            unselectedTextColor = colors.onSurfaceVariant,
                        ),
                    )
                }
            }
        },
    ) { innerPadding ->
        val contentModifier = Modifier
            .padding(innerPadding)
            .consumeWindowInsets(innerPadding)
            .imePadding()
        when (selectedTab) {
            AppTab.Dns -> DnsScreen(contentModifier)
            AppTab.Whois -> WhoisScreen(contentModifier)
            AppTab.Ping -> PingScreen(contentModifier)
            AppTab.Trace -> TracerouteScreen(contentModifier)
            AppTab.Network -> NetworkScreen(contentModifier)
        }
    }

    if (showAbout) AboutSheet(onDismiss = { showAbout = false })
}

@Preview(showBackground = true)
@Composable
private fun DNSToolkitAppPreview() {
    DNSToolkitTheme {
        DNSToolkitApp()
    }
}
