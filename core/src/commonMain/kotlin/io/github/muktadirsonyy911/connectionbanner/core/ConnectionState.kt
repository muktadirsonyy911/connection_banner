package io.github.muktadirsonyy911.connectionbanner.core

import kotlin.jvm.JvmOverloads
import kotlin.jvm.JvmStatic

/** What the app can reach right now. [wireName] is the name used by every platform's bridge. */
public enum class ConnectionStatus(public val wireName: String) {
    /** The server answers quickly. */
    CONNECTED("connected"),

    /** The server answers, but slowly. */
    SLOW("slow"),

    /** The internet works, but the app's server doesn't answer. */
    SERVER_UNREACHABLE("server_unreachable"),

    /** Joined to a Wi-Fi network that needs a sign-in page first. */
    CAPTIVE_PORTAL("captive_portal"),

    /** No internet at all: no network, or one that goes nowhere. */
    DISCONNECTED("disconnected"),
    ;

    /** Whether API calls can get through. */
    public val isOnline: Boolean get() = this == CONNECTED || this == SLOW
}

/** What the banner says. */
public enum class BannerType(public val wireName: String, public val canRetry: Boolean) {
    /** Joined to no network. */
    OFFLINE("offline", true),

    /** Mobile data is on but leads nowhere: often no data left, or a weak signal. */
    MOBILE_NO_INTERNET("mobile_no_internet", true),

    /** Joined to a Wi-Fi network that has no internet itself. */
    WIFI_NO_INTERNET("wifi_no_internet", true),

    /** Connected through a VPN that leads nowhere. */
    VPN_NO_INTERNET("vpn_no_internet", true),

    /** The user or the system keeps this app off the network. */
    APP_BLOCKED("app_blocked", true),

    /** The phone's date or time is wrong, so no secure connection works. */
    WRONG_CLOCK("wrong_clock", true),
    SERVER_UNREACHABLE("server_unreachable", true),
    CAPTIVE_PORTAL("captive_portal", true),
    SLOW("slow", false),

    /** Shown briefly after an outage the user could have noticed. */
    BACK_ONLINE("back_online", false),
    ;

    /**
     * Whether this phone has a settings page that can fix it, for
     * [ConnectionMonitor.openSettings]. An iPhone app can open only its own page.
     */
    public val hasSettings: Boolean get() = this in settingsBanners

    public companion object {
        /** The banner of that [wireName], or null. */
        @JvmStatic
        public fun of(wireName: String): BannerType? = entries.find { it.wireName == wireName }
    }
}

internal expect val settingsBanners: Set<BannerType>

public data class ConnectionState @JvmOverloads constructor(
    public val status: ConnectionStatus,
    /** The banner to show now, or null for none. */
    public val banner: BannerType?,
    /** Goes up by one each time the app gets back online: retry failed screens when it changes. */
    public val reconnectCount: Int,
    /**
     * True while a check asked for with [ConnectionMonitor.checkNow] (the banner's "Retry") runs,
     * as long as the app is not online. The checks the monitor makes by itself don't count.
     */
    public val checking: Boolean = false,
) {
    /** For the Flutter and React Native bridges. No "banner" key means no banner. */
    public fun toMap(): Map<String, Any> = buildMap {
        put("status", status.wireName)
        banner?.let { put("banner", it.wireName) }
        put("reconnectCount", reconnectCount)
        put("checking", checking)
    }
}

public fun interface ConnectionListener {
    /** Called on the main thread. */
    public fun onStateChanged(state: ConnectionState)
}
