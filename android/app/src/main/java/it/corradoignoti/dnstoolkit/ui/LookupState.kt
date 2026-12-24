package it.corradoignoti.dnstoolkit.ui

/** UI state of a one-shot network lookup. */
sealed interface LookupState<out T> {
    data object Idle : LookupState<Nothing>
    data object Loading : LookupState<Nothing>
    data class Success<T>(val value: T) : LookupState<T>
    data class Failure(val message: String?) : LookupState<Nothing>
}
