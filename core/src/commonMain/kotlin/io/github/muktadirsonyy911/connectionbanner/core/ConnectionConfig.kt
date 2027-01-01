package io.github.muktadirsonyy911.connectionbanner.core

import kotlin.jvm.JvmOverloads
import kotlin.jvm.JvmStatic

/**
 * What to check and how often. The defaults suit most apps; only [serverUrl] needs setting.
 * Values are read once, when the monitor is created.
 *
 * Without a [serverUrl] only the internet is checked, so "server unreachable" is never reported.
 */
public class ConnectionConfig @JvmOverloads constructor(public var serverUrl: String? = null) {
    /** Must answer 204 with no body when the internet works. */
    public var internetCheckUrl: String = "https://www.gstatic.com/generate_204"

    /**
     * Asked together with [internetCheckUrl], for networks where one of the two is blocked. Must
     * answer 204 too. Null asks only the first.
     */
    public var secondCheckUrl: String? = "https://cp.cloudflare.com/generate_204"

    /**
     * Some hotspots block https until the user signs in, which looks like "no internet". When the
     * https checks get no answer on Wi-Fi, this finds such a sign-in page: on Android by asking the
     * system, on iOS with the same addresses over plain http. That request is not encrypted; it
     * carries nothing about the app or the user.
     */
    public var signInPageCheck: Boolean = true

    /** How long one step of a check (connect, or read) may take. */
    public var probeTimeoutMs: Long = 6_000

    /**
     * Time between checks while connected, slow, or in trouble. While the server stays down the
     * last one grows, to at most 30 s.
     */
    public var connectedIntervalMs: Long = 45_000
    public var slowIntervalMs: Long = 20_000
    public var problemIntervalMs: Long = 5_000

    /** A check slower than [slowAfterMs] means "slow"; one within [recoverWithinMs] ends it. */
    public var slowAfterMs: Long = 2_500
    public var recoverWithinMs: Long = 1_200

    /** "Slow" too when the median of the last API answers is above this. */
    public var apiSlowAfterMs: Long = 6_000

    /** Whether a slow connection shows a banner. */
    public var showSlowBanner: Boolean = true

    /**
     * Banners never to show, such as [BannerType.BACK_ONLINE]. Each is hidden on its own, and the
     * status still tells what is wrong.
     */
    public var hiddenBanners: Set<BannerType> = emptySet()

    /** How long "Back online" stays, and how long an outage must last for it to show. */
    public var backOnlineDurationMs: Long = 2_500
    public var minOutageForBackOnlineMs: Long = 2_000

    internal fun copy(): ConnectionConfig {
        val from = this
        return ConnectionConfig(serverUrl).apply {
            internetCheckUrl = from.internetCheckUrl
            secondCheckUrl = from.secondCheckUrl
            signInPageCheck = from.signInPageCheck
            probeTimeoutMs = from.probeTimeoutMs
            connectedIntervalMs = from.connectedIntervalMs
            slowIntervalMs = from.slowIntervalMs
            problemIntervalMs = from.problemIntervalMs
            slowAfterMs = from.slowAfterMs
            recoverWithinMs = from.recoverWithinMs
            apiSlowAfterMs = from.apiSlowAfterMs
            showSlowBanner = from.showSlowBanner
            hiddenBanners = from.hiddenBanners.toSet()
            backOnlineDurationMs = from.backOnlineDurationMs
            minOutageForBackOnlineMs = from.minOutageForBackOnlineMs
        }
    }

    public companion object {
        /**
         * For the Flutter and React Native bridges: keys are this class's property names, and a
         * missing one keeps its default.
         */
        @JvmStatic
        public fun fromMap(map: Map<String, Any?>): ConnectionConfig =
            ConnectionConfig(map["serverUrl"] as? String).apply {
                fun ms(key: String, default: Long) = (map[key] as? Number)?.toLong() ?: default
                internetCheckUrl = map["internetCheckUrl"] as? String ?: internetCheckUrl
                if ("secondCheckUrl" in map) secondCheckUrl = map["secondCheckUrl"] as? String
                signInPageCheck = map["signInPageCheck"] as? Boolean ?: signInPageCheck
                probeTimeoutMs = ms("probeTimeoutMs", probeTimeoutMs)
                connectedIntervalMs = ms("connectedIntervalMs", connectedIntervalMs)
                slowIntervalMs = ms("slowIntervalMs", slowIntervalMs)
                problemIntervalMs = ms("problemIntervalMs", problemIntervalMs)
                slowAfterMs = ms("slowAfterMs", slowAfterMs)
                recoverWithinMs = ms("recoverWithinMs", recoverWithinMs)
                apiSlowAfterMs = ms("apiSlowAfterMs", apiSlowAfterMs)
                showSlowBanner = map["showSlowBanner"] as? Boolean ?: showSlowBanner
                (map["hiddenBanners"] as? Iterable<*>)?.let { names ->
                    hiddenBanners = names.mapNotNull { BannerType.of(it.toString()) }.toSet()
                }
                backOnlineDurationMs = ms("backOnlineDurationMs", backOnlineDurationMs)
                minOutageForBackOnlineMs =
                    ms("minOutageForBackOnlineMs", minOutageForBackOnlineMs)
            }
    }
}
