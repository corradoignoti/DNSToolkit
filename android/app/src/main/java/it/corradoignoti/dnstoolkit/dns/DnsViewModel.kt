package it.corradoignoti.dnstoolkit.dns

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import it.corradoignoti.dnstoolkit.ui.LookupState
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch

class DnsViewModel : ViewModel() {
    private val _state = MutableStateFlow<LookupState<List<DnsRecord>>>(LookupState.Idle)
    val state: StateFlow<LookupState<List<DnsRecord>>> = _state.asStateFlow()
    private var job: Job? = null

    fun lookup(host: String, type: DnsRecordType) {
        job?.cancel()
        job = viewModelScope.launch {
            _state.value = LookupState.Loading
            _state.value = try {
                LookupState.Success(DnsResolver.resolve(host, type))
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                LookupState.Failure(e.message)
            }
        }
    }

    fun clear() {
        job?.cancel()
        _state.value = LookupState.Idle
    }
}
