package io.github.muktadirsonyy911.connectionbanner.core

import kotlin.math.pow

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
    private class Probe(
        val status: ConnectionStatus,
        val latencyMs: Long,
        val wrongClock: Boolean = false,
    )

    private val server = config.serverUrl?.let(::originOf)

    private var status = ConnectionStatus.CONNECTED
    private var reconnectCount = 0

    private var network = NetworkType.OTHER

    /** Why there is no internet, while disconnected. */
    private var offlineBanner = BannerType.OFFLINE
    private var showBackOnline = false
    private var dismissed = false

    var state = ConnectionState(status, null, 0)
        private set

    private var stopped = false
    private var foreground = true
    private var checking = false
    private var checkAgain = false

    /** When the user asked for the check that runs, or null. */
    private var retryAtMs: Long? = null
    private var cancelRetryEnd: (() -> Unit)? = null

    /** Goes up on each network change: a check started before it is out of date. */
    private var epoch = 0

    /**
     * False until the first check ends. At launch the phone often reports "no network" for a
     * moment, so until then only a real check may say "offline".
     */
    private var settled = false

    /** Checks in a row that found the server down. */
    private var serverDownChecks = 0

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
        cancelRetryEnd?.invoke()
        platform.stop()
    }

    private fun onNetworkChanged(new: NetworkType) {
        if (stopped) return
        epoch++
        network = new
        serverDownChecks = 0
        // Say "offline" the moment the network drops; the check confirms it.
        if (new == NetworkType.NONE && settled) apply(ConnectionStatus.DISCONNECTED)
        check()
    }

    private fun onForegroundChanged(isForeground: Boolean) {
        if (stopped || foreground == isForeground) return
        foreground = isForeground
        serverDownChecks = 0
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

    /** Hides the banner until the status changes, or the network does while offline. */
    fun dismiss() {
        dismissed = true
        showBackOnline = false
        publish()
    }

    /** The user asks for a check, and sees that it runs. */
    fun retry() {
        if (stopped || !foreground) return
        cancelRetryEnd?.invoke()
        retryAtMs = platform.nowMs()
        publish()
        check()
    }

    /** A check can fail in a few ms: "Checking…" stays long enough to be seen. */
    private fun endRetry() {
        val since = retryAtMs ?: return
        val left = if (status.isOnline) 0 else since + RETRY_SHOWN_MS - platform.nowMs()
        cancelRetryEnd?.invoke()
        if (left > 0) {
            cancelRetryEnd = platform.schedule(left, ::endRetry)
        } else {
            retryAtMs = null
            publish()
        }
    }

    /** One check at a time; asking during a check runs one more after it. */
    fun check() {
        if (stopped || !foreground) return // Coming to the foreground checks again.
        if (checking) {
            checkAgain = true
            return
        }
        checking = true
        checkAgain = false
        cancelNextCheck?.invoke()
        val startedAt = epoch
        val startedAtMs = platform.nowMs()
        // Probed even when the phone reports no network: that can be wrong
        // (while a VPN switches), and the probe fails fast if it isn't.
        probe { first ->
            val quick = platform.nowMs() - startedAtMs < config.probeTimeoutMs
            if (!first.status.isOnline && status.isOnline && quick) {
                // From fine to a problem: confirm once, so one lost packet
                // doesn't flash the banner. A long wait is proof enough.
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
            when {
                probe.status.isOnline -> apply(speedOf(probe.latencyMs))
                probe.wrongClock -> apply(ConnectionStatus.DISCONNECTED, BannerType.WRONG_CLOCK)
                // Only Wi-Fi has sign-in pages. On mobile data it is the operator (no data left),
                // or a bad signal.
                probe.status == ConnectionStatus.CAPTIVE_PORTAL &&
                    (network == NetworkType.MOBILE || network == NetworkType.VPN) ->
                    apply(ConnectionStatus.DISCONNECTED)
                else -> apply(probe.status)
            }
        }
        if (checkAgain) {
            check()
            return
        }
        settled = true
        endRetry()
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
            ConnectionStatus.SERVER_UNREACHABLE -> serverDownDelay()
            else -> config.problemIntervalMs
        }
        cancelNextCheck = platform.schedule(delay, ::check)
    }

    /**
     * Longer each time, and not the same on every phone: a server that struggles must not get all
     * its users at once.
     */
    private fun serverDownDelay(): Long {
        val first = config.problemIntervalMs
        val longest = maxOf(first, SERVER_DOWN_LONGEST_MS)
        val delay = minOf(first * 1.5.pow(minOf(serverDownChecks++, 20)), longest.toDouble())
        return (delay * (0.8 + 0.4 * platform.random())).toLong()
    }

    /** [offline] is the banner if [new] is disconnected. */
    private fun apply(new: ConnectionStatus, offline: BannerType = bannerWithoutInternet()) {
        val before = status
        val otherReason = new == ConnectionStatus.DISCONNECTED && offline != offlineBanner
        if (new == before && !otherReason) return
        if (new == ConnectionStatus.DISCONNECTED) offlineBanner = offline
        if (new != before) serverDownChecks = 0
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
        val new = ConnectionState(
            status,
            banner(),
            reconnectCount,
            checking = retryAtMs != null && !status.isOnline,
        )
        if (new == state) return
        state = new
        onState(new)
    }

    private fun banner(): BannerType? = when {
        showBackOnline && status.isOnline && BannerType.BACK_ONLINE !in config.hiddenBanners ->
            BannerType.BACK_ONLINE
        dismissed -> null
        else -> when (status) {
            ConnectionStatus.CONNECTED -> null
            ConnectionStatus.SLOW -> if (config.showSlowBanner) BannerType.SLOW else null
            ConnectionStatus.SERVER_UNREACHABLE -> BannerType.SERVER_UNREACHABLE
            ConnectionStatus.CAPTIVE_PORTAL -> BannerType.CAPTIVE_PORTAL
            ConnectionStatus.DISCONNECTED -> offlineBanner
        }?.takeUnless { it in config.hiddenBanners }
    }

    private fun bannerWithoutInternet(): BannerType = when (network) {
        NetworkType.MOBILE -> BannerType.MOBILE_NO_INTERNET
        NetworkType.WIFI -> BannerType.WIFI_NO_INTERNET
        NetworkType.VPN -> BannerType.VPN_NO_INTERNET
        NetworkType.APP_BLOCKED -> BannerType.APP_BLOCKED
        NetworkType.NONE, NetworkType.OTHER -> BannerType.OFFLINE
    }

    /**
     * The app's server first. If it doesn't answer, or takes long to, the internet check tells
     * why.
     */
    private fun probe(done: (Probe) -> Unit) {
        val serverUrl = server ?: return probeInternet(ConnectionStatus.CONNECTED, done)
        val startedAt = platform.nowMs()
        var finished = false
        var serverFailed = false
        var asked = false
        var internet: Probe? = null

        fun finishIfKnown() {
            val result = internet ?: return
            if (finished || !serverFailed) return
            finished = true
            done(result)
        }

        fun askInternet() {
            if (asked || finished || stopped) return
            asked = true
            probeInternet(ConnectionStatus.SERVER_UNREACHABLE) {
                internet = it
                finishIfKnown()
            }
        }

        val cancelEarlyAsk = platform.schedule(config.slowAfterMs, ::askInternet)
        head(serverUrl) { answer ->
            cancelEarlyAsk()
            val code = (answer as? ProbeAnswer.Status)?.code
            val connected = Probe(ConnectionStatus.CONNECTED, platform.nowMs() - startedAt)
            if (code == null || code in NOT_THE_SERVER) {
                serverFailed = true
                askInternet()
                finishIfKnown()
            } else {
                finished = true
                if (code in 300..399 && serverUrl.startsWith("http:", ignoreCase = true)) {
                    // Without https a sign-in page can answer for the server.
                    probeInternet(ConnectionStatus.CONNECTED) {
                        done(if (it.status == ConnectionStatus.CAPTIVE_PORTAL) it else connected)
                    }
                } else {
                    done(connected)
                }
            }
        }
    }

    /** Asks two well-known addresses at once, as one of them may be blocked. */
    private fun probeInternet(whenWorking: ConnectionStatus, done: (Probe) -> Unit) {
        val startedAt = platform.nowMs()
        val urls = listOfNotNull(config.internetCheckUrl, config.secondCheckUrl).distinct()
        // With no data left, some operators keep a few sites open: one answer is not enough when
        // the app's server is out of reach too.
        val needed = if (
            whenWorking == ConnectionStatus.SERVER_UNREACHABLE && network == NetworkType.MOBILE
        ) urls.size else 1
        val answers = mutableListOf<ProbeAnswer>()
        var finished = false
        fun finish(status: ConnectionStatus, wrongClock: Boolean = false) {
            finished = true
            done(Probe(status, platform.nowMs() - startedAt, wrongClock))
        }
        for (url in urls) head(url) { answer ->
            if (finished) return@head
            answers += answer
            val working = answers.count { it == ProbeAnswer.Status(204) }
            when {
                working >= needed -> finish(whenWorking)
                answers.size < urls.size -> Unit
                working > 0 -> finish(ConnectionStatus.DISCONNECTED)
                answers.any { it is ProbeAnswer.Status || it == ProbeAnswer.InterceptedTls } ->
                    finish(ConnectionStatus.CAPTIVE_PORTAL)
                ProbeAnswer.WrongDate in answers ->
                    finish(ConnectionStatus.DISCONNECTED, wrongClock = true)
                network == NetworkType.WIFI && config.signInPageCheck -> findSignInPage(urls) {
                    finish(
                        if (it) ConnectionStatus.CAPTIVE_PORTAL else ConnectionStatus.DISCONNECTED,
                    )
                }
                else -> finish(ConnectionStatus.DISCONNECTED)
            }
        }
    }

    /**
     * [Platform.head] with a limit on the whole request: a stuck DNS lookup must not stop the
     * checks for good.
     */
    private fun head(url: String, callback: (ProbeAnswer) -> Unit) =
        withLimit<ProbeAnswer>(config.probeTimeoutMs * 2, ProbeAnswer.None, callback) {
            platform.head(url, config.probeTimeoutMs, it)
        }

    private fun findSignInPage(urls: List<String>, callback: (Boolean) -> Unit) =
        withLimit(config.probeTimeoutMs, false, callback) {
            platform.findSignInPage(urls, config.probeTimeoutMs, it)
        }

    /** Passes on the first answer, or [otherwise] if none came within [limitMs]. */
    private fun <T> withLimit(
        limitMs: Long,
        otherwise: T,
        callback: (T) -> Unit,
        ask: ((T) -> Unit) -> Unit,
    ) {
        var answered = false
        var cancelLimit: (() -> Unit)? = null
        fun answer(answer: T) {
            if (answered || stopped) return
            answered = true
            cancelLimit?.invoke()
            callback(answer)
        }
        cancelLimit = platform.schedule(limitMs) { answer(otherwise) }
        ask(::answer)
    }

    internal companion object {
        private const val API_TIMES_KEPT = 5
        private const val API_TIMES_NEEDED = 3
        private const val SERVER_DOWN_LONGEST_MS = 30_000L
        private const val RETRY_SHOWN_MS = 800L

        /** A gateway whose server is down (502 to 504), or a network that wants a sign-in (511). */
        private val NOT_THE_SERVER = setOf(502, 503, 504, 511)

        /** `https://host:port` of [url], or null if it isn't an http(s) address. */
        fun originOf(url: String): String? =
            Regex("^(https?://[^/?#\\s]+)", RegexOption.IGNORE_CASE).find(url.trim())?.value
    }
}
