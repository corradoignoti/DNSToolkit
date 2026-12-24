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

/** A completed lookup: what was asked, who answered, the raw text and its parsed summary. */
data class WhoisResult(val query: String, val response: WhoisResponse, val summary: WhoisSummary)

class WhoisViewModel : ViewModel() {
    private val _state = MutableStateFlow<LookupState<WhoisResult>>(LookupState.Idle)
    val state: StateFlow<LookupState<WhoisResult>> = _state.asStateFlow()
    private var job: Job? = null

    fun lookup(query: String) {
        job?.cancel()
        job = viewModelScope.launch {
            _state.value = LookupState.Loading
            _state.value = try {
                val response = WhoisService.lookup(query)
                LookupState.Success(WhoisResult(query.trim(), response, WhoisSummary.parse(response.text)))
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
