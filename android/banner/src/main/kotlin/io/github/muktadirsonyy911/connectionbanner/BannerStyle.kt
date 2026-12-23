package io.github.muktadirsonyy911.connectionbanner

import android.graphics.Typeface
import io.github.muktadirsonyy911.connectionbanner.core.BannerColors
import io.github.muktadirsonyy911.connectionbanner.core.BannerTexts
import io.github.muktadirsonyy911.connectionbanner.core.BannerType

/** The banner's look and words. */
public class BannerStyle {
    /** Null follows the phone's language: Bangla or English. */
    public var texts: BannerTexts? = null
    public var colors: BannerColors = BannerColors()

    /** Null uses the phone's font. */
    public var typeface: Typeface? = null

    /** Whether the user may close the banner. */
    public var dismissible: Boolean = true
}

/** The drawable for this banner, drawn in white. */
public val BannerType.iconRes: Int
    get() = when (this) {
        BannerType.OFFLINE -> R.drawable.connection_banner_offline
        BannerType.SERVER_UNREACHABLE -> R.drawable.connection_banner_server
        BannerType.CAPTIVE_PORTAL -> R.drawable.connection_banner_portal
        BannerType.SLOW -> R.drawable.connection_banner_slow
        BannerType.BACK_ONLINE -> R.drawable.connection_banner_online
    }

/** The drawable of the close button. */
public val closeIconRes: Int get() = R.drawable.connection_banner_close
