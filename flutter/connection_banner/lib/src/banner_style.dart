import 'package:flutter/widgets.dart';

import 'model.dart';

typedef BannerText = ({String title, String message});

/// The banner's look and words.
@immutable
class BannerStyle {
  const BannerStyle({
    this.texts = const {},
    this.retryLabel,
    this.dismissLabel,
    this.languageCode,
    this.colors = const {},
    this.textStyle = const TextStyle(),
    this.titleStyle = const TextStyle(),
    this.messageStyle = const TextStyle(),
    this.dismissible = true,
  });

  /// Replaces the words of some banners.
  final Map<BannerKind, BannerText> texts;
  final String? retryLabel;
  final String? dismissLabel;

  /// Language of the built-in words ("bn" or "en"); null follows the app.
  final String? languageCode;

  /// Replaces the colours of some banners. Text and icons are white.
  final Map<BannerKind, Color> colors;

  /// Merged into all the banner's text: set the app's font here. The title is
  /// 2 larger than this, and semi-bold.
  final TextStyle textStyle;

  /// Merged into the title (one line) and the "Retry" label, after [textStyle].
  final TextStyle titleStyle;

  /// Merged into the message (up to two lines), after [textStyle].
  final TextStyle messageStyle;

  /// Whether the user may close the banner.
  final bool dismissible;

  BannerText textOf(BannerKind kind, String language) =>
      texts[kind] ?? _words(language).texts[kind]!;

  String retryOf(String language) => retryLabel ?? _words(language).retry;

  String dismissOf(String language) => dismissLabel ?? _words(language).dismiss;

  Color colorOf(BannerKind kind) =>
      colors[kind] ??
      switch (kind) {
        BannerKind.offline => const Color(0xFFDC2626),
        BannerKind.serverUnreachable => const Color(0xFFC2410C),
        BannerKind.captivePortal => const Color(0xFFB45309),
        BannerKind.slow => const Color(0xFFA16207),
        BannerKind.backOnline => const Color(0xFF15803D),
      };

  _Words _words(String language) =>
      (languageCode ?? language) == 'bn' ? _bangla : _english;
}

typedef _Words = ({
  Map<BannerKind, BannerText> texts,
  String retry,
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
    BannerKind.serverUnreachable: (
      title: "Can't reach the server",
      message: "Your internet works, but our server doesn't. Try again soon.",
    ),
    BannerKind.captivePortal: (
      title: 'Wi-Fi sign-in needed',
      message: 'Sign in from your browser, or switch to mobile data.',
    ),
    BannerKind.slow: (
      title: 'Slow connection',
      message: 'Things may take longer to load.',
    ),
    BannerKind.backOnline: (
      title: 'Back online',
      message: "Refreshing what didn't load.",
    ),
  },
  retry: 'Retry',
  dismiss: 'Dismiss',
);

const _Words _bangla = (
  texts: {
    BannerKind.offline: (
      title: 'ইন্টারনেট সংযোগ নেই',
      message: 'Wi-Fi বা মোবাইল ডেটা দেখুন। নিজে থেকেই আবার যুক্ত হবে।',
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
      message: 'লোড হতে বেশি সময় লাগতে পারে।',
    ),
    BannerKind.backOnline: (
      title: 'আবার অনলাইনে',
      message: 'যা লোড হয়নি তা আবার লোড হচ্ছে।',
    ),
  },
  retry: 'আবার চেষ্টা',
  dismiss: 'বন্ধ করুন',
);
