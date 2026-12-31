package io.github.muktadirsonyy911.connectionbanner.core

/**
 * Watches the connection from [start] to [stop]. Every method may be called from any thread;
 * listeners are called on the main thread.
 *
 * Made by `AndroidConnectionMonitor.create` or `IosConnectionMonitor.create`.
 */
public class ConnectionMonitor internal constructor(
    config: ConnectionConfig,
    private val platform: Platform,
) {
    private val listeners = mutableListOf<ConnectionListener>()
    private var started = false
    private val engine = ConnectionEngine(config.copy(), platform) { state ->
        listeners.toList().forEach { it.onStateChanged(state) }
    }

    /** The latest state. Read it on the main thread. */
    public val state: ConnectionState get() = engine.state

    public fun start(): Unit = platform.onMain {
        if (!started) {
            started = true
            engine.start()
        }
    }

    /** Stops for good: create a new monitor to watch again. */
    public fun stop(): Unit = platform.onMain {
        listeners.clear()
        engine.stop()
    }

    /** Adds [listener] and tells it the current state. */
    public fun addListener(listener: ConnectionListener): Unit = platform.onMain {
        listeners.add(listener)
        listener.onStateChanged(engine.state)
    }

    public fun removeListener(listener: ConnectionListener): Unit = platform.onMain {
        listeners.remove(listener)
    }

    /** Checks the connection now (the banner's "Retry"). */
    public fun checkNow(): Unit = platform.onMain { engine.check() }

    /**
     * Opens the phone's settings page that can fix [type] (the banner's "Settings"). Does nothing
     * if there is none: see [BannerType.hasSettings].
     */
    public fun openSettings(type: BannerType): Unit = platform.onMain {
        if (type.hasSettings) platform.openSettings(type)
    }

    /** Hides the banner until the status changes. */
    public fun dismissBanner(): Unit = platform.onMain { engine.dismiss() }

    /** Tell it that an API call got no answer because of the network. */
    public fun reportNetworkFailure(): Unit = platform.onMain { engine.apiFailed() }

    /** Tell it that the server answered an API call (any HTTP status) after [tookMs]. */
    public fun reportServerAnswered(tookMs: Long): Unit =
        platform.onMain { engine.apiAnswered(tookMs) }
}
