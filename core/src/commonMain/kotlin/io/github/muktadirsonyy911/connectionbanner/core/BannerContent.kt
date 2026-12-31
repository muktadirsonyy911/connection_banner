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

        /**
         * Bangla ("bn"), Hindi ("hi"), Arabic ("ar") or Spanish ("es"), with or without a region
         * ("bn-BD", "bn_BD"); English for everything else.
         */
        @JvmStatic
        public fun forLanguage(languageTag: String): BannerTexts =
            when (languageTag.lowercase().split('-', '_').first()) {
                "bn" -> bangla()
                "hi" -> hindi()
                "ar" -> arabic()
                "es" -> spanish()
                else -> english()
            }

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

        @JvmStatic
        public fun hindi(): BannerTexts = BannerTexts(
            mutableMapOf(
                BannerType.OFFLINE to Pair(
                    "इंटरनेट कनेक्शन नहीं है",
                    "Wi-Fi या मोबाइल डेटा देखें। कनेक्शन अपने आप जुड़ जाएगा।",
                ),
                BannerType.MOBILE_NO_INTERNET to Pair(
                    "मोबाइल डेटा में इंटरनेट नहीं",
                    "डेटा चालू है, पर इंटरनेट नहीं। बैलेंस या सिग्नल देखें।",
                ),
                BannerType.WIFI_NO_INTERNET to Pair(
                    "Wi-Fi में इंटरनेट नहीं",
                    "Wi-Fi जुड़ा है, पर इंटरनेट नहीं। राउटर या मोबाइल डेटा देखें।",
                ),
                BannerType.VPN_NO_INTERNET to Pair(
                    "VPN में इंटरनेट नहीं",
                    "VPN जुड़ा है, पर इंटरनेट नहीं। VPN बंद करके देखें।",
                ),
                BannerType.APP_BLOCKED to Pair(
                    "इस ऐप का डेटा बंद है",
                    "सेटिंग में डेटा चालू करें या Wi-Fi से जुड़ें।",
                ),
                BannerType.WRONG_CLOCK to Pair(
                    "तारीख और समय देखें",
                    "फ़ोन का समय गलत लगता है। सेटिंग में ऑटोमैटिक करें।",
                ),
                BannerType.SERVER_UNREACHABLE to Pair(
                    "सर्वर से संपर्क नहीं हो रहा",
                    "आपका इंटरनेट चल रहा है। कुछ मिनट बाद फिर कोशिश करें।",
                ),
                BannerType.CAPTIVE_PORTAL to Pair(
                    "Wi-Fi में साइन इन करें",
                    "ब्राउज़र से साइन इन करें या मोबाइल डेटा इस्तेमाल करें।",
                ),
                BannerType.SLOW to Pair(
                    "धीमा कनेक्शन",
                    "कुछ चीज़ें लोड होने में ज़्यादा समय लग सकता है।",
                ),
                BannerType.BACK_ONLINE to Pair(
                    "फिर से ऑनलाइन",
                    "आपका कनेक्शन वापस आ गया है।",
                ),
            ),
            retry = "फिर कोशिश",
            settings = "सेटिंग",
            checking = "जाँच हो रही है…",
            dismiss = "बंद करें",
        )

        @JvmStatic
        public fun arabic(): BannerTexts = BannerTexts(
            mutableMapOf(
                BannerType.OFFLINE to Pair(
                    "لا يوجد اتصال بالإنترنت",
                    "تحقق من Wi-Fi أو بيانات الجوال. سنعيد الاتصال تلقائيًا.",
                ),
                BannerType.MOBILE_NO_INTERNET to Pair(
                    "بيانات الجوال بلا إنترنت",
                    "متصل، لكن بلا إنترنت. تحقق من الرصيد أو الإشارة.",
                ),
                BannerType.WIFI_NO_INTERNET to Pair(
                    "شبكة Wi-Fi بلا إنترنت",
                    "متصل، لكن بلا إنترنت. تحقق من الراوتر أو استخدم بيانات الجوال.",
                ),
                BannerType.VPN_NO_INTERNET to Pair(
                    "اتصال VPN بلا إنترنت",
                    "متصل، لكن بلا إنترنت. تحقق من VPN أو أوقفه.",
                ),
                BannerType.APP_BLOCKED to Pair(
                    "البيانات متوقفة لهذا التطبيق",
                    "اسمح له باستخدام البيانات من الإعدادات، أو اتصل بشبكة Wi-Fi.",
                ),
                BannerType.WRONG_CLOCK to Pair(
                    "تحقق من التاريخ والوقت",
                    "يبدو أن الوقت غير صحيح. اضبطه تلقائيًا من الإعدادات.",
                ),
                BannerType.SERVER_UNREACHABLE to Pair(
                    "تعذر الوصول إلى الخادم",
                    "الإنترنت لديك يعمل. حاول مرة أخرى بعد بضع دقائق.",
                ),
                BannerType.CAPTIVE_PORTAL to Pair(
                    "يلزم تسجيل الدخول إلى Wi-Fi",
                    "سجّل الدخول من المتصفح، أو استخدم بيانات الجوال.",
                ),
                BannerType.SLOW to Pair(
                    "الاتصال بطيء",
                    "قد يستغرق تحميل بعض المحتوى وقتًا أطول.",
                ),
                BannerType.BACK_ONLINE to Pair(
                    "عاد الاتصال",
                    "تمت استعادة اتصالك بالإنترنت.",
                ),
            ),
            retry = "أعد المحاولة",
            settings = "الإعدادات",
            checking = "جارٍ التحقق…",
            dismiss = "إغلاق",
        )

        @JvmStatic
        public fun spanish(): BannerTexts = BannerTexts(
            mutableMapOf(
                BannerType.OFFLINE to Pair(
                    "Sin conexión a internet",
                    "Revisa el Wi-Fi o tus datos. Te reconectaremos.",
                ),
                BannerType.MOBILE_NO_INTERNET to Pair(
                    "Datos sin internet",
                    "Conectado, sin internet. Revisa tu saldo o la señal.",
                ),
                BannerType.WIFI_NO_INTERNET to Pair(
                    "Wi-Fi sin internet",
                    "Conectado, sin internet. Revisa el router o usa tus datos.",
                ),
                BannerType.VPN_NO_INTERNET to Pair(
                    "VPN sin internet",
                    "Conectado, sin internet. Revisa la VPN o apágala.",
                ),
                BannerType.APP_BLOCKED to Pair(
                    "La app no tiene datos",
                    "Actívalos en Ajustes o conéctate a una red Wi-Fi.",
                ),
                BannerType.WRONG_CLOCK to Pair(
                    "Revisa la fecha y la hora",
                    "La hora parece incorrecta. Ponla en automático en Ajustes.",
                ),
                BannerType.SERVER_UNREACHABLE to Pair(
                    "El servidor no responde",
                    "Tu internet funciona. Inténtalo en unos minutos.",
                ),
                BannerType.CAPTIVE_PORTAL to Pair(
                    "Inicia sesión en el Wi-Fi",
                    "Hazlo desde el navegador o usa los datos móviles.",
                ),
                BannerType.SLOW to Pair(
                    "Conexión lenta",
                    "Parte del contenido puede tardar más en cargar.",
                ),
                BannerType.BACK_ONLINE to Pair(
                    "De nuevo en línea",
                    "Se ha restablecido tu conexión.",
                ),
            ),
            retry = "Reintentar",
            settings = "Ajustes",
            checking = "Comprobando…",
            dismiss = "Cerrar",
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
