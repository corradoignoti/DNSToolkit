package it.corradoignoti.dnstoolkit.whois

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import it.corradoignoti.dnstoolkit.ui.LookupState
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch

class WhoisViewModel : ViewModel() {
    private val _state = MutableStateFlow<LookupState<String>>(LookupState.Idle)
    val state: StateFlow<LookupState<String>> = _state.asStateFlow()
    private var job: Job? = null

    fun lookup(query: String) {
        job?.cancel()
        job = viewModelScope.launch {
            _state.value = LookupState.Loading
            _state.value = try {
                LookupState.Success(WhoisService.lookup(query))
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                LookupState.Failure(e.message ?: e.javaClass.simpleName)
            }
        }
    }

    fun clear() {
        job?.cancel()
        _state.value = LookupState.Idle
    }
}
