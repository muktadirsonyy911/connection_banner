package io.github.muktadirsonyy911.connectionbanner.core

/**
 * Decides the [ConnectionState]. Main thread only.
 *
 * Its behaviour is fixed by spec/scenarios.json, which the Dart engine (Flutter web) must pass
 * too: change the scenarios first, then both engines.
 */
internal class ConnectionEngine(
    private val config: ConnectionConfig,
    private val platform: Platform,
    private val onState: (ConnectionState) -> Unit,
) {
    private class Probe(val status: ConnectionStatus, val latencyMs: Long)

    private val server = config.serverUrl?.let(::originOf)

    private var status = ConnectionStatus.CONNECTED
    private var reconnectCount = 0
    private var showBackOnline = false
    private var dismissed = false

    var state = ConnectionState(status, null, 0)
        private set

    private var stopped = false
    private var foreground = true
    private var checking = false
    private var checkAgain = false

    /** Goes up on each network change: a check started before it is out of date. */
    private var epoch = 0

    /**
     * False until the first check ends. At launch the phone often reports "no network" for a
     * moment, so until then only a real check may say "offline".
     */
    private var settled = false

    private var offlineSinceMs: Long? = null
    private var cancelNextCheck: (() -> Unit)? = null
    private var cancelBackOnline: (() -> Unit)? = null

    /** How long the last real API answers took, most recent last. */
    private val apiTimes = ArrayDeque<Long>()

    fun start() {
        platform.startLifecycleUpdates(::onForegroundChanged)
        platform.startNetworkUpdates(::onNetworkChanged)
        check()
    }

    fun stop() {
        stopped = true
        cancelNextCheck?.invoke()
        cancelBackOnline?.invoke()
        platform.stop()
    }

    private fun onNetworkChanged(hasNetwork: Boolean) {
        if (stopped) return
        epoch++
        // Say "offline" the moment the network drops; the check confirms it.
        if (!hasNetwork && settled) apply(ConnectionStatus.DISCONNECTED)
        check()
    }

    private fun onForegroundChanged(isForeground: Boolean) {
        if (stopped || foreground == isForeground) return
        foreground = isForeground
        if (isForeground) check() else cancelNextCheck?.invoke()
    }

    /** An API call got no answer at all. */
    fun apiFailed() = check()

    /** The server answered an API call, with any status. */
    fun apiAnswered(tookMs: Long) {
        apiTimes.addLast(tookMs)
        if (apiTimes.size > API_TIMES_KEPT) apiTimes.removeFirst()
        // Recheck if we thought the server was out of reach, or if answers
        // have turned slow or quick again.
        if (!status.isOnline || (status == ConnectionStatus.CONNECTED) == apiSlow()) check()
    }

    /** Hides the banner until the status changes. */
    fun dismiss() {
        dismissed = true
        showBackOnline = false
        publish()
    }

    /** One check at a time; asking during a check runs one more after it. */
    fun check() {
        if (stopped) return
        if (checking) {
            checkAgain = true
            return
        }
        checking = true
        checkAgain = false
        cancelNextCheck?.invoke()
        val startedAt = epoch
        // Probed even when the phone reports no network: that can be wrong
        // (while a VPN switches), and the probe fails fast if it isn't.
        probe { first ->
            if (!first.status.isOnline && status.isOnline) {
                // From fine to a problem: confirm once, so one lost packet
                // doesn't flash the banner.
                probe { finish(it, startedAt) }
            } else {
                finish(first, startedAt)
            }
        }
    }

    private fun finish(probe: Probe, startedAt: Int) {
        checking = false
        if (startedAt != epoch) {
            checkAgain = true // The network changed meanwhile.
        } else {
            apply(if (probe.status.isOnline) speedOf(probe.latencyMs) else probe.status)
        }
        if (checkAgain) {
            check()
            return
        }
        settled = true
        scheduleNext()
    }

    /** Leaving "slow" needs a clearly quick check, so the edge doesn't flap. */
    private fun speedOf(latencyMs: Long): ConnectionStatus {
        val limit =
            if (status == ConnectionStatus.SLOW) config.recoverWithinMs else config.slowAfterMs
        return if (latencyMs > limit || apiSlow()) ConnectionStatus.SLOW else ConnectionStatus.CONNECTED
    }

    private fun apiSlow(): Boolean =
        apiTimes.size >= API_TIMES_NEEDED &&
            apiTimes.sorted()[apiTimes.size / 2] > config.apiSlowAfterMs

    private fun scheduleNext() {
        cancelNextCheck?.invoke()
        if (!foreground || stopped) return
        val delay = when (status) {
            ConnectionStatus.CONNECTED -> config.connectedIntervalMs
            ConnectionStatus.SLOW -> config.slowIntervalMs
            else -> config.problemIntervalMs
        }
        cancelNextCheck = platform.schedule(delay, ::check)
    }

    private fun apply(new: ConnectionStatus) {
        val before = status
        if (new == before) return
        status = new
        dismissed = false
        if (!before.isOnline && new.isOnline) {
            reconnectCount++
            val since = offlineSinceMs
            offlineSinceMs = null
            if (since != null && platform.nowMs() - since > config.minOutageForBackOnlineMs) {
                showBackOnline = true
                cancelBackOnline?.invoke()
                cancelBackOnline = platform.schedule(config.backOnlineDurationMs) {
                    showBackOnline = false
                    publish()
                }
            }
        } else if (!new.isOnline) {
            if (before.isOnline) offlineSinceMs = platform.nowMs()
            cancelBackOnline?.invoke()
            showBackOnline = false
        }
        publish()
    }

    private fun publish() {
        val new = ConnectionState(status, banner(), reconnectCount)
        if (new == state) return
        state = new
        onState(new)
    }

    private fun banner(): BannerType? = when {
        showBackOnline && status.isOnline -> BannerType.BACK_ONLINE
        dismissed -> null
        else -> when (status) {
            ConnectionStatus.CONNECTED -> null
            ConnectionStatus.SLOW -> if (config.showSlowBanner) BannerType.SLOW else null
            ConnectionStatus.SERVER_UNREACHABLE -> BannerType.SERVER_UNREACHABLE
            ConnectionStatus.CAPTIVE_PORTAL -> BannerType.CAPTIVE_PORTAL
            ConnectionStatus.DISCONNECTED -> BannerType.OFFLINE
        }
    }

    /** The app's server first; if it doesn't answer, the internet check tells why. */
    private fun probe(done: (Probe) -> Unit) {
        val serverUrl = server ?: return probeInternet(ConnectionStatus.CONNECTED, done)
        val startedAt = platform.nowMs()
        head(serverUrl) { answer ->
            if (answer is ProbeAnswer.Status) {
                done(Probe(ConnectionStatus.CONNECTED, platform.nowMs() - startedAt))
            } else {
                probeInternet(ConnectionStatus.SERVER_UNREACHABLE, done)
            }
        }
    }

    private fun probeInternet(whenWorking: ConnectionStatus, done: (Probe) -> Unit) {
        val startedAt = platform.nowMs()
        head(config.internetCheckUrl) { answer ->
            val result = when (answer) {
                is ProbeAnswer.Status ->
                    if (answer.code == 204) whenWorking else ConnectionStatus.CAPTIVE_PORTAL
                ProbeAnswer.InterceptedTls -> ConnectionStatus.CAPTIVE_PORTAL
                ProbeAnswer.None -> ConnectionStatus.DISCONNECTED
            }
            done(Probe(result, platform.nowMs() - startedAt))
        }
    }

    /**
     * [Platform.head] with a limit on the whole request: a stuck DNS lookup must not stop the
     * checks for good.
     */
    private fun head(url: String, callback: (ProbeAnswer) -> Unit) {
        var answered = false
        var cancelLimit: (() -> Unit)? = null
        fun answer(answer: ProbeAnswer) {
            if (answered || stopped) return
            answered = true
            cancelLimit?.invoke()
            callback(answer)
        }
        cancelLimit = platform.schedule(config.probeTimeoutMs * 2) { answer(ProbeAnswer.None) }
        platform.head(url, config.probeTimeoutMs, ::answer)
    }

    internal companion object {
        private const val API_TIMES_KEPT = 5
        private const val API_TIMES_NEEDED = 3

        /** `https://host:port` of [url], or null if it isn't an http(s) address. */
        fun originOf(url: String): String? =
            Regex("^(https?://[^/?#\\s]+)", RegexOption.IGNORE_CASE).find(url.trim())?.value
    }
}
