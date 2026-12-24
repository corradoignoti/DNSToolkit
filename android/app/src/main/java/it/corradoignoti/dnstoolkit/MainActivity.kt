package it.corradoignoti.dnstoolkit

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.consumeWindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.padding
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Info
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.LargeTopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.input.nestedscroll.nestedScroll
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.tooling.preview.Preview
import it.corradoignoti.dnstoolkit.dns.DnsScreen
import it.corradoignoti.dnstoolkit.network.NetworkScreen
import it.corradoignoti.dnstoolkit.ping.PingScreen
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

/** Root scaffold: top app bar with the About action and a bottom navigation bar with the five tabs. */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun DNSToolkitApp() {
    var selectedTab by rememberSaveable { mutableStateOf(AppTab.Dns) }
    val scrollBehavior = TopAppBarDefaults.exitUntilCollapsedScrollBehavior()

    Scaffold(
        modifier = Modifier.nestedScroll(scrollBehavior.nestedScrollConnection),
        topBar = {
            LargeTopAppBar(
                title = { Text(stringResource(selectedTab.titleRes)) },
                actions = {
                    // TODO: open the About screen (step 4).
                    IconButton(onClick = {}) {
                        Icon(Icons.Outlined.Info, contentDescription = stringResource(R.string.action_about))
                    }
                },
                scrollBehavior = scrollBehavior,
            )
        },
        bottomBar = {
            NavigationBar {
                AppTab.entries.forEach { tab ->
                    NavigationBarItem(
                        selected = tab == selectedTab,
                        onClick = { selectedTab = tab },
                        icon = { Icon(tab.icon, contentDescription = null) },
                        label = { Text(stringResource(tab.titleRes)) },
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
            AppTab.Network -> NetworkScreen(contentModifier)
            else -> PlaceholderScreen(contentModifier)
        }
    }
}

/** Temporary content for tabs whose feature has not been ported yet. */
@Composable
fun PlaceholderScreen(modifier: Modifier = Modifier) {
    Box(modifier = modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
        Text(
            text = stringResource(R.string.placeholder_coming_soon),
            style = MaterialTheme.typography.bodyLarge,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
        )
    }
}

@Preview(showBackground = true)
@Composable
private fun DNSToolkitAppPreview() {
    DNSToolkitTheme(dynamicColor = false) {
        DNSToolkitApp()
    }
}
