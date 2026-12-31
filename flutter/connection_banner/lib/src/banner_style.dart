import 'package:flutter/widgets.dart';

import 'model.dart';

typedef BannerText = ({String title, String message});

/// The edge of the screen the banner sits at.
enum BannerPosition { top, bottom }

/// The banner's look, place and words.
@immutable
class BannerStyle {
  const BannerStyle({
    this.texts = const {},
    this.retryLabel,
    this.settingsLabel,
    this.checkingLabel,
    this.dismissLabel,
    this.languageCode,
    this.colors = const {},
    this.textStyle = const TextStyle(),
    this.titleStyle = const TextStyle(),
    this.messageStyle = const TextStyle(),
    this.dismissible = true,
    this.settingsButton = true,
    this.position = BannerPosition.top,
    this.bottomOffset = 0,
  }) : assert(bottomOffset >= 0);

  /// Replaces the words of some banners.
  final Map<BannerKind, BannerText> texts;
  final String? retryLabel;
  final String? settingsLabel;

  /// In the place of the message while "Retry" checks.
  final String? checkingLabel;
  final String? dismissLabel;

  /// Language of the built-in words: "en", "bn", "hi", "ar" or "es"; null
  /// follows the app.
  final String? languageCode;

  /// Replaces the colours of some banners. Text and icons are white.
  final Map<BannerKind, Color> colors;

  /// Merged into all the banner's text: set the app's font here. The title is
  /// 2 larger than this, and semi-bold.
  final TextStyle textStyle;

  /// Merged into the title (one line) and the button, after [textStyle].
  final TextStyle titleStyle;

  /// Merged into the message (up to two lines), after [textStyle].
  final TextStyle messageStyle;

  /// Whether the user may close the banner.
  final bool dismissible;

  /// Whether a banner that the phone's settings can fix has a "Settings"
  /// button, in the place of "Retry". The connection is checked again when the
  /// user comes back.
  final bool settingsButton;

  /// At the bottom, the banner moves above the keyboard while that is open.
  final BannerPosition position;

  /// Keeps a [BannerPosition.bottom] banner above the app's own bottom bar: the
  /// height of that bar, without the phone's navigation bar or home indicator.
  /// 80 for a Material 3 `NavigationBar`.
  final double bottomOffset;

  BannerText textOf(BannerKind kind, String language) =>
      texts[kind] ?? texts[_fallback(kind)] ?? _words(language).texts[kind]!;

  String retryOf(String language) => retryLabel ?? _words(language).retry;

  String settingsOf(String language) =>
      settingsLabel ?? _words(language).settings;

  String checkingOf(String language) =>
      checkingLabel ?? _words(language).checking;

  String dismissOf(String language) => dismissLabel ?? _words(language).dismiss;

  Color colorOf(BannerKind kind) =>
      colors[kind] ??
      colors[_fallback(kind)] ??
      switch (kind) {
        BannerKind.offline ||
        BannerKind.mobileNoInternet ||
        BannerKind.wifiNoInternet ||
        BannerKind.vpnNoInternet ||
        BannerKind.appBlocked ||
        BannerKind.wrongClock => const Color(0xFFDC2626),
        BannerKind.serverUnreachable => const Color(0xFFC2410C),
        BannerKind.captivePortal => const Color(0xFFB45309),
        BannerKind.slow => const Color(0xFFA16207),
        BannerKind.backOnline => const Color(0xFF15803D),
      };

  /// The app's own words and colour for "offline" serve every other reason for
  /// no internet too, until it sets their own.
  static BannerKind? _fallback(BannerKind kind) => switch (kind) {
    BannerKind.mobileNoInternet ||
    BannerKind.wifiNoInternet ||
    BannerKind.vpnNoInternet ||
    BannerKind.appBlocked ||
    BannerKind.wrongClock => BannerKind.offline,
    _ => null,
  };

  _Words _words(String language) => switch (languageCode ?? language) {
    'bn' => _bangla,
    'hi' => _hindi,
    'ar' => _arabic,
    'es' => _spanish,
    _ => _english,
  };
}

typedef _Words = ({
  Map<BannerKind, BannerText> texts,
  String retry,
  String settings,
  String checking,
  String dismiss,
});

// The same words as spec/banner.json; a test compares them.
const _Words _english = (
  texts: {
    BannerKind.offline: (
      title: 'No internet connection',
      message:
          "Check your Wi-Fi or mobile data. We'll reconnect automatically.",
    ),
    BannerKind.mobileNoInternet: (
      title: 'Mobile data has no internet',
      message: "Connected, but offline. Check your data balance or signal.",
    ),
    BannerKind.wifiNoInternet: (
      title: 'Wi-Fi has no internet',
      message: "Connected, but offline. Check your router or use mobile data.",
    ),
    BannerKind.vpnNoInternet: (
      title: 'VPN has no internet',
      message: "Connected, but offline. Check your VPN or turn it off.",
    ),
    BannerKind.appBlocked: (
      title: 'Data is off for this app',
      message: 'Allow it to use data in Settings, or connect to Wi-Fi.',
    ),
    BannerKind.wrongClock: (
      title: 'Check your date and time',
      message: "The clock seems wrong. Set it to automatic in Settings.",
    ),
    BannerKind.serverUnreachable: (
      title: "Can't reach the server",
      message: "Your internet is working. Please try again in a few minutes.",
    ),
    BannerKind.captivePortal: (
      title: 'Wi-Fi sign-in needed',
      message: 'Sign in from your browser, or switch to mobile data.',
    ),
    BannerKind.slow: (
      title: 'Slow connection',
      message: 'Some content may take longer to load.',
    ),
    BannerKind.backOnline: (
      title: 'Back online',
      message: "Your connection has been restored.",
    ),
  },
  retry: 'Retry',
  settings: 'Settings',
  checking: 'Checking…',
  dismiss: 'Dismiss',
);

const _Words _bangla = (
  texts: {
    BannerKind.offline: (
      title: 'ইন্টারনেট সংযোগ নেই',
      message: 'Wi-Fi বা মোবাইল ডেটা দেখুন। নিজে থেকেই আবার যুক্ত হবে।',
    ),
    BannerKind.mobileNoInternet: (
      title: 'মোবাইল ডেটায় ইন্টারনেট নেই',
      message: 'ডেটা চালু, কিন্তু ইন্টারনেট নেই। ব্যালেন্স বা সিগন্যাল দেখুন।',
    ),
    BannerKind.wifiNoInternet: (
      title: 'Wi-Fi-তে ইন্টারনেট নেই',
      message:
          'Wi-Fi যুক্ত, কিন্তু ইন্টারনেট নেই। রাউটার বা মোবাইল ডেটা দেখুন।',
    ),
    BannerKind.vpnNoInternet: (
      title: 'VPN-এ ইন্টারনেট নেই',
      message: 'VPN যুক্ত, কিন্তু ইন্টারনেট নেই। VPN বন্ধ করে দেখুন।',
    ),
    BannerKind.appBlocked: (
      title: 'এই অ্যাপের ডেটা বন্ধ',
      message: 'Settings-এ অ্যাপের ডেটা চালু করুন, অথবা Wi-Fi নিন।',
    ),
    BannerKind.wrongClock: (
      title: 'তারিখ ও সময় দেখুন',
      message: 'ফোনের সময় ভুল মনে হচ্ছে। Settings-এ স্বয়ংক্রিয় করুন।',
    ),
    BannerKind.serverUnreachable: (
      title: 'সার্ভারে পৌঁছানো যাচ্ছে না',
      message: 'ইন্টারনেট আছে, সার্ভার সাড়া দিচ্ছে না। একটু পর চেষ্টা করুন।',
    ),
    BannerKind.captivePortal: (
      title: 'Wi-Fi-তে সাইন ইন প্রয়োজন',
      message: 'ব্রাউজারে সাইন ইন করুন, অথবা মোবাইল ডেটা ব্যবহার করুন।',
    ),
    BannerKind.slow: (
      title: 'ধীর সংযোগ',
      message: 'কিছু তথ্য লোড হতে বেশি সময় লাগতে পারে।',
    ),
    BannerKind.backOnline: (
      title: 'আবার অনলাইনে',
      message: 'আপনার সংযোগ ফিরে এসেছে।',
    ),
  },
  retry: 'আবার চেষ্টা',
  settings: 'সেটিংস',
  checking: 'দেখা হচ্ছে…',
  dismiss: 'বন্ধ করুন',
);

const _Words _hindi = (
  texts: {
    BannerKind.offline: (
      title: 'इंटरनेट कनेक्शन नहीं है',
      message: 'Wi-Fi या मोबाइल डेटा देखें। कनेक्शन अपने आप जुड़ जाएगा।',
    ),
    BannerKind.mobileNoInternet: (
      title: 'मोबाइल डेटा में इंटरनेट नहीं',
      message: 'डेटा चालू है, पर इंटरनेट नहीं। बैलेंस या सिग्नल देखें।',
    ),
    BannerKind.wifiNoInternet: (
      title: 'Wi-Fi में इंटरनेट नहीं',
      message: 'Wi-Fi जुड़ा है, पर इंटरनेट नहीं। राउटर या मोबाइल डेटा देखें।',
    ),
    BannerKind.vpnNoInternet: (
      title: 'VPN में इंटरनेट नहीं',
      message: 'VPN जुड़ा है, पर इंटरनेट नहीं। VPN बंद करके देखें।',
    ),
    BannerKind.appBlocked: (
      title: 'इस ऐप का डेटा बंद है',
      message: 'सेटिंग में डेटा चालू करें या Wi-Fi से जुड़ें।',
    ),
    BannerKind.wrongClock: (
      title: 'तारीख और समय देखें',
      message: 'फ़ोन का समय गलत लगता है। सेटिंग में ऑटोमैटिक करें।',
    ),
    BannerKind.serverUnreachable: (
      title: 'सर्वर से संपर्क नहीं हो रहा',
      message: 'आपका इंटरनेट चल रहा है। कुछ मिनट बाद फिर कोशिश करें।',
    ),
    BannerKind.captivePortal: (
      title: 'Wi-Fi में साइन इन करें',
      message: 'ब्राउज़र से साइन इन करें या मोबाइल डेटा इस्तेमाल करें।',
    ),
    BannerKind.slow: (
      title: 'धीमा कनेक्शन',
      message: 'कुछ चीज़ें लोड होने में ज़्यादा समय लग सकता है।',
    ),
    BannerKind.backOnline: (
      title: 'फिर से ऑनलाइन',
      message: 'आपका कनेक्शन वापस आ गया है।',
    ),
  },
  retry: 'फिर कोशिश',
  settings: 'सेटिंग',
  checking: 'जाँच हो रही है…',
  dismiss: 'बंद करें',
);

const _Words _arabic = (
  texts: {
    BannerKind.offline: (
      title: 'لا يوجد اتصال بالإنترنت',
      message: 'تحقق من Wi-Fi أو بيانات الجوال. سنعيد الاتصال تلقائيًا.',
    ),
    BannerKind.mobileNoInternet: (
      title: 'بيانات الجوال بلا إنترنت',
      message: 'متصل، لكن بلا إنترنت. تحقق من الرصيد أو الإشارة.',
    ),
    BannerKind.wifiNoInternet: (
      title: 'شبكة Wi-Fi بلا إنترنت',
      message: 'متصل، لكن بلا إنترنت. تحقق من الراوتر أو استخدم بيانات الجوال.',
    ),
    BannerKind.vpnNoInternet: (
      title: 'اتصال VPN بلا إنترنت',
      message: 'متصل، لكن بلا إنترنت. تحقق من VPN أو أوقفه.',
    ),
    BannerKind.appBlocked: (
      title: 'البيانات متوقفة لهذا التطبيق',
      message: 'اسمح له باستخدام البيانات من الإعدادات، أو اتصل بشبكة Wi-Fi.',
    ),
    BannerKind.wrongClock: (
      title: 'تحقق من التاريخ والوقت',
      message: 'يبدو أن الوقت غير صحيح. اضبطه تلقائيًا من الإعدادات.',
    ),
    BannerKind.serverUnreachable: (
      title: 'تعذر الوصول إلى الخادم',
      message: 'الإنترنت لديك يعمل. حاول مرة أخرى بعد بضع دقائق.',
    ),
    BannerKind.captivePortal: (
      title: 'يلزم تسجيل الدخول إلى Wi-Fi',
      message: 'سجّل الدخول من المتصفح، أو استخدم بيانات الجوال.',
    ),
    BannerKind.slow: (
      title: 'الاتصال بطيء',
      message: 'قد يستغرق تحميل بعض المحتوى وقتًا أطول.',
    ),
    BannerKind.backOnline: (
      title: 'عاد الاتصال',
      message: 'تمت استعادة اتصالك بالإنترنت.',
    ),
  },
  retry: 'أعد المحاولة',
  settings: 'الإعدادات',
  checking: 'جارٍ التحقق…',
  dismiss: 'إغلاق',
);

const _Words _spanish = (
  texts: {
    BannerKind.offline: (
      title: 'Sin conexión a internet',
      message: 'Revisa el Wi-Fi o tus datos. Te reconectaremos.',
    ),
    BannerKind.mobileNoInternet: (
      title: 'Datos sin internet',
      message: 'Conectado, sin internet. Revisa tu saldo o la señal.',
    ),
    BannerKind.wifiNoInternet: (
      title: 'Wi-Fi sin internet',
      message: 'Conectado, sin internet. Revisa el router o usa tus datos.',
    ),
    BannerKind.vpnNoInternet: (
      title: 'VPN sin internet',
      message: 'Conectado, sin internet. Revisa la VPN o apágala.',
    ),
    BannerKind.appBlocked: (
      title: 'La app no tiene datos',
      message: 'Actívalos en Ajustes o conéctate a una red Wi-Fi.',
    ),
    BannerKind.wrongClock: (
      title: 'Revisa la fecha y la hora',
      message: 'La hora parece incorrecta. Ponla en automático en Ajustes.',
    ),
    BannerKind.serverUnreachable: (
      title: 'El servidor no responde',
      message: 'Tu internet funciona. Inténtalo en unos minutos.',
    ),
    BannerKind.captivePortal: (
      title: 'Inicia sesión en el Wi-Fi',
      message: 'Hazlo desde el navegador o usa los datos móviles.',
    ),
    BannerKind.slow: (
      title: 'Conexión lenta',
      message: 'Parte del contenido puede tardar más en cargar.',
    ),
    BannerKind.backOnline: (
      title: 'De nuevo en línea',
      message: 'Se ha restablecido tu conexión.',
    ),
  },
  retry: 'Reintentar',
  settings: 'Ajustes',
  checking: 'Comprobando…',
  dismiss: 'Cerrar',
);
