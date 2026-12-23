package io.github.muktadirsonyy911.connectionbanner.core

/** How one HEAD request ended. */
internal sealed interface ProbeAnswer {
    /** Any HTTP answer, even an error page. */
    data class Status(val code: Int) : ProbeAnswer

    /** Someone else answered for the server: a Wi-Fi sign-in page. */
    data object InterceptedTls : ProbeAnswer

    data object None : ProbeAnswer
}

/** What the engine needs from the phone. Every callback arrives on the main thread. */
internal interface Platform {
    /** A clock that never goes back. */
    fun nowMs(): Long

    /** Runs [action] on the main thread after [delayMs]; the result cancels it. */
    fun schedule(delayMs: Long, action: () -> Unit): () -> Unit

    /** Runs [action] on the main thread: now if already there. */
    fun onMain(action: () -> Unit)

    /** A HEAD request on a new connection, without following redirects. */
    fun head(url: String, timeoutMs: Long, callback: (ProbeAnswer) -> Unit)

    /** Reports whether the phone has a network, now and each time its network changes. */
    fun startNetworkUpdates(onChange: (hasNetwork: Boolean) -> Unit)

    fun startLifecycleUpdates(onChange: (foreground: Boolean) -> Unit)

    fun stop()
}
