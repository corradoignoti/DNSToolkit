package it.corradoignoti.dnstoolkit.network.lan

import android.app.Application
import android.net.ConnectivityManager
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

data class LanUiState(
    val isLoading: Boolean = true,
    val isRefreshing: Boolean = false,
    val interfaces: List<NetworkInterfaceInfo> = emptyList(),
)

class LanViewModel(application: Application) : AndroidViewModel(application) {
    private val service = NetworkInterfaceService(application.getSystemService(ConnectivityManager::class.java))

    private val _state = MutableStateFlow(LanUiState())
    val state: StateFlow<LanUiState> = _state.asStateFlow()

    init {
        load(isRefresh = false)
    }

    fun refresh() = load(isRefresh = true)

    private fun load(isRefresh: Boolean) {
        _state.update { it.copy(isLoading = !isRefresh, isRefreshing = isRefresh) }
        viewModelScope.launch {
            val interfaces = withContext(Dispatchers.IO) { service.enumerate() }
            _state.value = LanUiState(isLoading = false, isRefreshing = false, interfaces = interfaces)
        }
    }
}
