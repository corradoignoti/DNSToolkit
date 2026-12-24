// Top-level build file. Plugins are declared here and applied in the modules.
// The Kotlin Android plugin is only declared to pin the Kotlin Gradle Plugin version
// used by AGP's built-in Kotlin support; it is not applied to any module.
plugins {
    alias(libs.plugins.android.application) apply false
    alias(libs.plugins.kotlin.android) apply false
    alias(libs.plugins.kotlin.compose) apply false
}
