package io.github.muktadirsonyy911.connectionbanner.core

import kotlin.jvm.JvmField
import kotlin.jvm.JvmStatic

/** The banner's words. Change any of them, or start from [forLanguage]. */
public class BannerTexts private constructor(
    private val byType: MutableMap<BannerType, Pair<String, String>>,
    public var retry: String,
    public var dismiss: String,
) {
    public fun title(type: BannerType): String = byType.getValue(type).first

    public fun message(type: BannerType): String = byType.getValue(type).second

    /** Replaces the words of one banner; returns this, to chain. */
    public fun set(type: BannerType, title: String, message: String): BannerTexts {
        byType[type] = title to message
        return this
    }

    public companion object {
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
                BannerType.SERVER_UNREACHABLE to Pair(
                    "Can't reach the server",
                    "Your internet works, but the server isn't answering. Please try again shortly.",
                ),
                BannerType.CAPTIVE_PORTAL to Pair(
                    "Wi-Fi sign-in needed",
                    "This Wi-Fi needs you to sign in. Open your browser to sign in, or switch to mobile data.",
                ),
                BannerType.SLOW to Pair("Slow connection", "Things may take longer to load."),
                BannerType.BACK_ONLINE to Pair("Back online", "Refreshing what didn't load."),
            ),
            retry = "Retry",
            dismiss = "Dismiss",
        )

        @JvmStatic
        public fun bangla(): BannerTexts = BannerTexts(
            mutableMapOf(
                BannerType.OFFLINE to Pair(
                    "ইন্টারনেট সংযোগ নেই",
                    "আপনার Wi-Fi বা মোবাইল ডেটা পরীক্ষা করুন। সংযোগ ফিরলে স্বয়ংক্রিয়ভাবে যুক্ত হবে।",
                ),
                BannerType.SERVER_UNREACHABLE to Pair(
                    "সার্ভারে পৌঁছানো যাচ্ছে না",
                    "আপনার ইন্টারনেট চালু আছে, কিন্তু সার্ভার সাড়া দিচ্ছে না। কিছুক্ষণ পর আবার চেষ্টা করুন।",
                ),
                BannerType.CAPTIVE_PORTAL to Pair(
                    "Wi-Fi-তে সাইন ইন প্রয়োজন",
                    "এই Wi-Fi ব্যবহার করতে সাইন ইন করতে হবে। ব্রাউজার খুলে সাইন ইন করুন, অথবা মোবাইল ডেটা ব্যবহার করুন।",
                ),
                BannerType.SLOW to Pair("ধীর সংযোগ", "লোড হতে বেশি সময় লাগতে পারে।"),
                BannerType.BACK_ONLINE to Pair("আবার অনলাইনে", "যা লোড হয়নি তা আবার লোড হচ্ছে।"),
            ),
            retry = "আবার চেষ্টা",
            dismiss = "বন্ধ করুন",
        )
    }
}

/** The banner's colours, as 0xAARRGGBB. White text passes WCAG AA on each. */
public class BannerColors {
    @JvmField public var offline: Int = 0xFFDC2626.toInt()
    @JvmField public var serverUnreachable: Int = 0xFFC2410C.toInt()
    @JvmField public var captivePortal: Int = 0xFFB45309.toInt()
    @JvmField public var slow: Int = 0xFFA16207.toInt()
    @JvmField public var backOnline: Int = 0xFF15803D.toInt()

    public fun of(type: BannerType): Int = when (type) {
        BannerType.OFFLINE -> offline
        BannerType.SERVER_UNREACHABLE -> serverUnreachable
        BannerType.CAPTIVE_PORTAL -> captivePortal
        BannerType.SLOW -> slow
        BannerType.BACK_ONLINE -> backOnline
    }
}
