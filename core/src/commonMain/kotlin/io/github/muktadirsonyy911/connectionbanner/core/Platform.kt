package io.github.muktadirsonyy911.connectionbanner.core

import kotlin.random.Random

/** How one HEAD request ended. */
internal sealed interface ProbeAnswer {
    /** Any HTTP answer, even an error page. */
    data class Status(val code: Int) : ProbeAnswer

    /** Someone else answered for the server: a Wi-Fi sign-in page. */
    data object InterceptedTls : ProbeAnswer

    /** The certificate is out of its dates: for a well-known site, the phone's clock is wrong. */
    data object WrongDate : ProbeAnswer

    data object None : ProbeAnswer
}

/** What the phone is joined to, which says nothing about whether it leads anywhere. */
internal enum class NetworkType {
    NONE, WIFI, MOBILE, VPN,

    /** There is one, but the user or the system keeps this app off it. */
    APP_BLOCKED,
    OTHER,
}

/** What the engine needs from the phone. Every callback arrives on the main thread. */
internal interface Platform {
    /** A clock that never goes back. */
    fun nowMs(): Long

    /** From 0 to 1: spreads the checks of many phones. */
    fun random(): Double = Random.nextDouble()

    /** Runs [action] on the main thread after [delayMs]; the result cancels it. */
    fun schedule(delayMs: Long, action: () -> Unit): () -> Unit

    /** Runs [action] on the main thread: now if already there. */
    fun onMain(action: () -> Unit)

    /** A HEAD request on a new connection, without following redirects. */
    fun head(url: String, timeoutMs: Long, callback: (ProbeAnswer) -> Unit)

    /**
     * Looks for a Wi-Fi sign-in page that blocks https, after [urls] got no answer. An answer may
     * never come.
     */
    fun findSignInPage(urls: List<String>, timeoutMs: Long, callback: (found: Boolean) -> Unit)

    /** Reports the phone's network, now and each time it changes. */
    fun startNetworkUpdates(onChange: (NetworkType) -> Unit)

    fun startLifecycleUpdates(onChange: (foreground: Boolean) -> Unit)

    /** Opens the settings page for one of [settingsBanners]. */
    fun openSettings(type: BannerType)

    fun stop()
}
