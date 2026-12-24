package it.corradoignoti.dnstoolkit.trace

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

sealed interface TraceStatus {
    data object Idle : TraceStatus
    data class Resolving(val host: String) : TraceStatus
    data class HostNotFound(val host: String) : TraceStatus
    data class Tracing(val address: String, val maxHops: Int) : TraceStatus
    data class Reached(val address: String) : TraceStatus
    data object NotReached : TraceStatus
    data object NoResponse : TraceStatus
    data class Failed(val message: String?) : TraceStatus
    data object Aborted : TraceStatus
}

data class TraceUiState(
    val isRunning: Boolean = false,
    val status: TraceStatus = TraceStatus.Idle,
    val hops: List<TraceHop> = emptyList(),
)

class TracerouteViewModel : ViewModel() {
    private val _state = MutableStateFlow(TraceUiState())
    val state: StateFlow<TraceUiState> = _state.asStateFlow()
    private var job: Job? = null

    fun start(host: String, maxHops: Int, probesPerHop: Int) {
        job?.cancel()
        job = viewModelScope.launch {
            _state.value = TraceUiState(isRunning = true, status = TraceStatus.Resolving(host))
            val address = TracerouteService.resolveIpv4(host)
            if (address == null) {
                _state.value = TraceUiState(status = TraceStatus.HostNotFound(host))
                return@launch
            }
            val ip = address.hostAddress.orEmpty()
            _state.update { it.copy(status = TraceStatus.Tracing(ip, maxHops)) }
            try {
                TracerouteService.trace(address, maxHops, probesPerHop, TIMEOUT_MS).collect { hop ->
                    _state.update { it.copy(hops = it.hops + hop) }
                }
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                _state.update { it.copy(isRunning = false, status = TraceStatus.Failed(e.message)) }
                return@launch
            }
            _state.update {
                val status = when {
                    it.hops.any { hop -> hop.reachedDestination } -> TraceStatus.Reached(ip)
                    it.hops.all { hop -> hop.ipAddress == null } -> TraceStatus.NoResponse
                    else -> TraceStatus.NotReached
                }
                it.copy(isRunning = false, status = status)
            }
        }
    }

    fun stop() {
        job?.cancel()
        _state.update { it.copy(isRunning = false, status = TraceStatus.Aborted) }
    }

    private companion object {
        const val TIMEOUT_MS = 3_000
    }
}
