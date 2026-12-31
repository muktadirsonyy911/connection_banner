package io.github.muktadirsonyy911.connectionbanner.core

import kotlin.jvm.JvmField
import kotlin.jvm.JvmStatic

/** The banner's words. Change any of them, or start from [forLanguage]. */
public class BannerTexts private constructor(
    private val byType: MutableMap<BannerType, Pair<String, String>>,
    public var retry: String,
    public var settings: String,
    public var checking: String,
    public var dismiss: String,
) {
    public fun title(type: BannerType): String = byType.getValue(type).first

    public fun message(type: BannerType): String = byType.getValue(type).second

    private val replaced = mutableSetOf<BannerType>()

    /**
     * Replaces the words of one banner; returns this, to chain. Your words for
     * [BannerType.OFFLINE] also serve every other reason for no internet, until you set those.
     */
    public fun set(type: BannerType, title: String, message: String): BannerTexts {
        replaced += type
        byType[type] = title to message
        if (type == BannerType.OFFLINE) {
            for (other in NO_INTERNET) {
                if (other !in replaced) byType[other] = title to message
            }
        }
        return this
    }

    public companion object {
        private val NO_INTERNET = listOf(
            BannerType.MOBILE_NO_INTERNET,
            BannerType.WIFI_NO_INTERNET,
            BannerType.VPN_NO_INTERNET,
            BannerType.APP_BLOCKED,
            BannerType.WRONG_CLOCK,
        )

        /** Bangla for "bn" (also "bn-BD", "bn_BD"); English for everything else. */
        @JvmStatic
        public fun forLanguage(languageTag: String): BannerTexts =
            if (languageTag.lowercase().split('-', '_').first() == "bn") bangla() else english()

        @JvmStatic
        public fun english(): BannerTexts = BannerTexts(
            mutableMapOf(
                BannerType.OFFLINE to Pair(
                    "No internet connection",
                    "Check your Wi-Fi or mobile data. We'll reconnect automatically.",
                ),
                BannerType.MOBILE_NO_INTERNET to Pair(
                    "Mobile data has no internet",
                    "Connected, but offline. Check your data balance or signal.",
                ),
                BannerType.WIFI_NO_INTERNET to Pair(
                    "Wi-Fi has no internet",
                    "Connected, but offline. Check your router or use mobile data.",
                ),
                BannerType.VPN_NO_INTERNET to Pair(
                    "VPN has no internet",
                    "Connected, but offline. Check your VPN or turn it off.",
                ),
                BannerType.APP_BLOCKED to Pair(
                    "Data is off for this app",
                    "Allow it to use data in Settings, or connect to Wi-Fi.",
                ),
                BannerType.WRONG_CLOCK to Pair(
                    "Check your date and time",
                    "The clock seems wrong. Set it to automatic in Settings.",
                ),
                BannerType.SERVER_UNREACHABLE to Pair(
                    "Can't reach the server",
                    "Your internet is working. Please try again in a few minutes.",
                ),
                BannerType.CAPTIVE_PORTAL to Pair(
                    "Wi-Fi sign-in needed",
                    "Sign in from your browser, or switch to mobile data.",
                ),
                BannerType.SLOW to Pair("Slow connection", "Some content may take longer to load."),
                BannerType.BACK_ONLINE to Pair("Back online", "Your connection has been restored."),
            ),
            retry = "Retry",
            settings = "Settings",
            checking = "Checking…",
            dismiss = "Dismiss",
        )

        @JvmStatic
        public fun bangla(): BannerTexts = BannerTexts(
            mutableMapOf(
                BannerType.OFFLINE to Pair(
                    "ইন্টারনেট সংযোগ নেই",
                    "Wi-Fi বা মোবাইল ডেটা দেখুন। নিজে থেকেই আবার যুক্ত হবে।",
                ),
                BannerType.MOBILE_NO_INTERNET to Pair(
                    "মোবাইল ডেটায় ইন্টারনেট নেই",
                    "ডেটা চালু, কিন্তু ইন্টারনেট নেই। ব্যালেন্স বা সিগন্যাল দেখুন।",
                ),
                BannerType.WIFI_NO_INTERNET to Pair(
                    "Wi-Fi-তে ইন্টারনেট নেই",
                    "Wi-Fi যুক্ত, কিন্তু ইন্টারনেট নেই। রাউটার বা মোবাইল ডেটা দেখুন।",
                ),
                BannerType.VPN_NO_INTERNET to Pair(
                    "VPN-এ ইন্টারনেট নেই",
                    "VPN যুক্ত, কিন্তু ইন্টারনেট নেই। VPN বন্ধ করে দেখুন।",
                ),
                BannerType.APP_BLOCKED to Pair(
                    "এই অ্যাপের ডেটা বন্ধ",
                    "Settings-এ অ্যাপের ডেটা চালু করুন, অথবা Wi-Fi নিন।",
                ),
                BannerType.WRONG_CLOCK to Pair(
                    "তারিখ ও সময় দেখুন",
                    "ফোনের সময় ভুল মনে হচ্ছে। Settings-এ স্বয়ংক্রিয় করুন।",
                ),
                BannerType.SERVER_UNREACHABLE to Pair(
                    "সার্ভারে পৌঁছানো যাচ্ছে না",
                    "ইন্টারনেট আছে, সার্ভার সাড়া দিচ্ছে না। একটু পর চেষ্টা করুন।",
                ),
                BannerType.CAPTIVE_PORTAL to Pair(
                    "Wi-Fi-তে সাইন ইন প্রয়োজন",
                    "ব্রাউজারে সাইন ইন করুন, অথবা মোবাইল ডেটা ব্যবহার করুন।",
                ),
                BannerType.SLOW to Pair("ধীর সংযোগ", "কিছু তথ্য লোড হতে বেশি সময় লাগতে পারে।"),
                BannerType.BACK_ONLINE to Pair("আবার অনলাইনে", "আপনার সংযোগ ফিরে এসেছে।"),
            ),
            retry = "আবার চেষ্টা",
            settings = "সেটিংস",
            checking = "দেখা হচ্ছে…",
            dismiss = "বন্ধ করুন",
        )
    }
}

/** The banner's colours, as 0xAARRGGBB. White text passes WCAG AA on each. */
public class BannerColors {
    @JvmField public var offline: Int = 0xFFDC2626.toInt()

    /** Null follows [offline]. */
    @JvmField public var mobileNoInternet: Int? = null
    @JvmField public var wifiNoInternet: Int? = null
    @JvmField public var vpnNoInternet: Int? = null
    @JvmField public var appBlocked: Int? = null
    @JvmField public var wrongClock: Int? = null

    @JvmField public var serverUnreachable: Int = 0xFFC2410C.toInt()
    @JvmField public var captivePortal: Int = 0xFFB45309.toInt()
    @JvmField public var slow: Int = 0xFFA16207.toInt()
    @JvmField public var backOnline: Int = 0xFF15803D.toInt()

    public fun of(type: BannerType): Int = when (type) {
        BannerType.OFFLINE -> offline
        BannerType.MOBILE_NO_INTERNET -> mobileNoInternet ?: offline
        BannerType.WIFI_NO_INTERNET -> wifiNoInternet ?: offline
        BannerType.VPN_NO_INTERNET -> vpnNoInternet ?: offline
        BannerType.APP_BLOCKED -> appBlocked ?: offline
        BannerType.WRONG_CLOCK -> wrongClock ?: offline
        BannerType.SERVER_UNREACHABLE -> serverUnreachable
        BannerType.CAPTIVE_PORTAL -> captivePortal
        BannerType.SLOW -> slow
        BannerType.BACK_ONLINE -> backOnline
    }
}
