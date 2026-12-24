package it.corradoignoti.dnstoolkit.network.myip

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

data class MyIpUiState(
    val isLoading: Boolean = false,
    val ipInfo: IpInfo? = null,
    val geoInfo: GeoInfo? = null,
    val errorMessage: String? = null,
)

class MyIpViewModel : ViewModel() {
    private val _state = MutableStateFlow(MyIpUiState())
    val state: StateFlow<MyIpUiState> = _state.asStateFlow()
    private var job: Job? = null

    init {
        refresh()
    }

    fun refresh() {
        job?.cancel()
        job = viewModelScope.launch {
            _state.value = MyIpUiState(isLoading = true)
            val ipInfo = try {
                MyIpService.fetchIpInfo()
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                _state.value = MyIpUiState(errorMessage = e.message ?: e.javaClass.simpleName)
                return@launch
            }
            _state.value = MyIpUiState(ipInfo = ipInfo)
            // Geolocation failures are silent: the IP info is still shown (as on iOS).
            try {
                val geo = MyIpService.fetchGeoInfo(ipInfo.ipAddr)
                _state.update { it.copy(geoInfo = geo) }
            } catch (e: CancellationException) {
                throw e
            } catch (_: Exception) {
            }
        }
    }
}
