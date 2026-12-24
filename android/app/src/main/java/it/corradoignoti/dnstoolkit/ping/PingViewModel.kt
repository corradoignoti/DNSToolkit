package it.corradoignoti.dnstoolkit.ping

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import it.corradoignoti.dnstoolkit.icmp.IcmpSocket
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

sealed interface PingStatus {
    data object Idle : PingStatus
    data class Resolving(val host: String) : PingStatus
    data class HostNotFound(val host: String) : PingStatus
    data class Running(val address: String, val type: PingType, val sequence: Int, val count: Int) : PingStatus
    data object Completed : PingStatus
    data object Aborted : PingStatus
}

data class PingUiState(
    val isRunning: Boolean = false,
    val status: PingStatus = PingStatus.Idle,
    val replies: List<PingReply> = emptyList(),
    val statistics: PingStatistics? = null,
    /** True when ICMP sockets were not available and the test fell back to TCP. */
    val fellBackToTcp: Boolean = false,
    /** Resolved address and the ping type actually used, kept after the test ends. */
    val address: String? = null,
    val type: PingType? = null,
    val count: Int = 0,
)

class PingViewModel : ViewModel() {
    private val _state = MutableStateFlow(PingUiState())
    val state: StateFlow<PingUiState> = _state.asStateFlow()
    private var job: Job? = null

    fun start(host: String, type: PingType, count: Int) {
        job?.cancel()
        job = viewModelScope.launch {
            _state.value = PingUiState(isRunning = true, status = PingStatus.Resolving(host))
            val address = PingService.resolve(host)
            if (address == null) {
                _state.value = PingUiState(status = PingStatus.HostNotFound(host))
                return@launch
            }

            val icmp = if (type == PingType.ICMP) {
                withContext(Dispatchers.IO) { runCatching { IcmpSocket.open(address) }.getOrNull() }
            } else {
                null
            }
            val effectiveType = if (type == PingType.ICMP && icmp == null) PingType.TCP else type
            _state.update {
                it.copy(
                    fellBackToTcp = effectiveType != type,
                    address = address.hostAddress,
                    type = effectiveType,
                    count = count,
                )
            }

            try {
                for (sequence in 1..count) {
                    _state.update {
                        it.copy(status = PingStatus.Running(address.hostAddress.orEmpty(), effectiveType, sequence, count))
                    }
                    val rtt = withContext(Dispatchers.IO) {
                        if (icmp != null) {
                            (icmp.probe(address, sequence, PingService.ICMP_TIMEOUT_MS) as? IcmpSocket.Probe.Reply)?.rttMs
                        } else {
                            PingService.tcpConnect(address)
                        }
                    }
                    _state.update { it.copy(replies = it.replies + PingReply(sequence, rtt)) }
                    if (sequence < count) delay(1_000)
                }
                _state.update {
                    it.copy(isRunning = false, status = PingStatus.Completed, statistics = PingStatistics.from(it.replies))
                }
            } finally {
                icmp?.close()
            }
        }
    }

    fun stop() {
        job?.cancel()
        _state.update { it.copy(isRunning = false, status = PingStatus.Aborted) }
    }
}
