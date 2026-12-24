package it.corradoignoti.dnstoolkit.ui.theme

import androidx.compose.material3.Typography
import androidx.compose.ui.text.ExperimentalTextApi
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontVariation
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.sp
import it.corradoignoti.dnstoolkit.R

/** JetBrains Mono (variable font, SIL OFL 1.1), used for every technical value. */
@OptIn(ExperimentalTextApi::class)
val MonoFontFamily = FontFamily(
    listOf(FontWeight.Normal, FontWeight.Medium, FontWeight.SemiBold, FontWeight.Bold).map { weight ->
        Font(
            R.font.jetbrains_mono,
            weight = weight,
            variationSettings = FontVariation.Settings(FontVariation.weight(weight.weight)),
        )
    },
)

private val Default = Typography()

/** Material type scale with bolder titles; sizes in sp so they follow the system font size. */
val AppTypography = Default.copy(
    headlineLarge = Default.headlineLarge.copy(fontWeight = FontWeight.Bold, fontSize = 34.sp, lineHeight = 40.sp),
    titleLarge = Default.titleLarge.copy(fontWeight = FontWeight.SemiBold),
    titleMedium = Default.titleMedium.copy(fontWeight = FontWeight.SemiBold),
    titleSmall = Default.titleSmall.copy(fontWeight = FontWeight.SemiBold),
    labelLarge = Default.labelLarge.copy(fontWeight = FontWeight.SemiBold),
)

/** Monospaced variant of [style], for addresses, records and timings. */
fun TextStyle.mono(weight: FontWeight = FontWeight.Medium): TextStyle =
    copy(fontFamily = MonoFontFamily, fontWeight = weight)
