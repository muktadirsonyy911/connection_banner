package io.github.muktadirsonyy911.connectionbanner

import android.graphics.Typeface
import io.github.muktadirsonyy911.connectionbanner.core.BannerColors
import io.github.muktadirsonyy911.connectionbanner.core.BannerTexts
import io.github.muktadirsonyy911.connectionbanner.core.BannerType

/** The edge of the screen the banner sits at. */
public enum class BannerPosition { TOP, BOTTOM }

/** The banner's look, place and words. */
public class BannerStyle {
    /** Null follows the phone's language: Bangla or English. */
    public var texts: BannerTexts? = null
    public var colors: BannerColors = BannerColors()

    /** Null uses the phone's font. */
    public var typeface: Typeface? = null

    /**
     * Text appearances (`R.style...`) for the title with the button, and for the message:
     * size, colour, weight and font. 0 keeps the built-in look. [typeface] wins over their font.
     */
    public var titleTextAppearance: Int = 0
    public var messageTextAppearance: Int = 0

    /** Whether the user may close the banner. */
    public var dismissible: Boolean = true

    /**
     * Whether a banner that the phone's settings can fix has a "Settings" button, in the place of
     * "Retry". The connection is checked again when the user comes back.
     */
    public var settingsButton: Boolean = true

    /** At the bottom, the banner moves above the keyboard while that is open. */
    public var position: BannerPosition = BannerPosition.TOP

    /**
     * Keeps a [BannerPosition.BOTTOM] banner above the app's own bottom bar: the height of that
     * bar in dp, without the phone's navigation bar. 80 for a Material 3 navigation bar.
     */
    public var bottomOffsetDp: Int = 0
}

/** The drawable for this banner, drawn in white. */
public val BannerType.iconRes: Int
    get() = when (this) {
        BannerType.OFFLINE -> R.drawable.connection_banner_offline
        BannerType.MOBILE_NO_INTERNET -> R.drawable.connection_banner_mobile
        BannerType.WIFI_NO_INTERNET -> R.drawable.connection_banner_wifi
        BannerType.VPN_NO_INTERNET -> R.drawable.connection_banner_vpn
        BannerType.APP_BLOCKED -> R.drawable.connection_banner_blocked
        BannerType.WRONG_CLOCK -> R.drawable.connection_banner_clock
        BannerType.SERVER_UNREACHABLE -> R.drawable.connection_banner_server
        BannerType.CAPTIVE_PORTAL -> R.drawable.connection_banner_portal
        BannerType.SLOW -> R.drawable.connection_banner_slow
        BannerType.BACK_ONLINE -> R.drawable.connection_banner_online
    }

/** The drawable of the close button. */
public val closeIconRes: Int get() = R.drawable.connection_banner_close
