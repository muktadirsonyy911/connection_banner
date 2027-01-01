import 'dart:convert';
import 'dart:io';

import 'package:connection_banner/connection_banner.dart';
import 'package:connection_banner/src/source.dart';
import 'package:flutter/foundation.dart';
// The package supports Flutter versions from before material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _FakeSource implements ConnectionSource {
  final List<String> calls = [];

  @override
  void start(ConnectionConfig config, void Function(ConnectionInfo) onInfo) =>
      calls.add('start ${config.serverUrl}');
  @override
  void checkNow() => calls.add('checkNow');
  @override
  void openSettings(BannerKind kind) => calls.add('settings ${kind.name}');
  @override
  void dismissBanner() => calls.add('dismiss');
  @override
  void reportNetworkFailure() => calls.add('failure');
  @override
  void reportServerAnswered(Duration took) => calls.add('answer');
}

Widget _app({
  Widget? home,
  BannerStyle style = const BannerStyle(),
  Locale locale = const Locale('en'),
}) => WidgetsApp(
  color: const Color(0xFFFFFFFF),
  locale: locale,
  supportedLocales: const [Locale('en'), Locale('bn')],
  localizationsDelegates: const [DefaultWidgetsLocalizations.delegate],
  builder: ConnectionBanner.init(serverUrl: 'https://a.com', style: style),
  pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
    settings: settings,
    pageBuilder: (context, _, _) => builder(context),
  ),
  home: home ?? const SizedBox.expand(),
);

const ConnectionInfo _offline = ConnectionInfo(
  status: ConnectionStatus.disconnected,
  banner: BannerKind.offline,
);

const BannerStyle _retryOnly = BannerStyle(settingsButton: false);

void main() {
  final ConnectionMonitor monitor = ConnectionMonitor.instance;
  final _FakeSource source = _FakeSource();
  ConnectionSource.instance = source;

  setUp(() {
    source.calls.clear();
    monitor.debugSet(const ConnectionInfo());
  });

  test('words and colours match spec/banner.json', () {
    final Map<String, dynamic> spec =
        jsonDecode(File('../../spec/banner.json').readAsStringSync())
            as Map<String, dynamic>;
    const BannerStyle style = BannerStyle();
    for (final String language in ['en', 'bn', 'hi', 'ar', 'es']) {
      final Map<String, dynamic> want =
          (spec['texts'] as Map<String, dynamic>)[language]
              as Map<String, dynamic>;
      for (final BannerKind kind in BannerKind.values) {
        final BannerText text = style.textOf(kind, language);
        expect([text.title, text.message], want[kind.wireName]);
      }
      expect(style.retryOf(language), want['retry']);
      expect(style.settingsOf(language), want['settings']);
      expect(style.checkingOf(language), want['checking']);
      expect(style.dismissOf(language), want['dismiss']);
    }
    for (final BannerKind kind in BannerKind.values) {
      final String hex = style
          .colorOf(kind)
          .toARGB32()
          .toRadixString(16)
          .substring(2)
          .toUpperCase();
      expect('#$hex', (spec['colors'] as Map<String, dynamic>)[kind.wireName]);
    }
  });

  test('the banners with a settings page match spec/banner.json', () {
    final Map<String, dynamic> spec =
        jsonDecode(File('../../spec/banner.json').readAsStringSync())
            as Map<String, dynamic>;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    for (final (platform, name) in [
      (TargetPlatform.android, 'android'),
      (TargetPlatform.iOS, 'ios'),
      (TargetPlatform.macOS, null),
    ]) {
      debugDefaultTargetPlatformOverride = platform;
      expect(
        [
          for (final kind in BannerKind.values)
            if (kind.hasSettings) kind.wireName,
        ],
        unorderedEquals(
          ((spec['settings'] as Map<String, dynamic>)[name] ?? const [])
              as List<Object?>,
        ),
      );
    }
  });

  test('hidden banners reach the native side', () {
    const ConnectionConfig config = ConnectionConfig(
      hiddenBanners: {BannerKind.backOnline},
    );
    expect(config.toMap()['hiddenBanners'], ['back_online']);
    expect(config.toMap()['signInPageCheck'], isTrue);
  });

  test("the app's own offline look serves Wi-Fi and mobile data too", () {
    const BannerText own = (title: 'Hors ligne', message: '');
    const BannerText wifi = (title: 'Wi-Fi', message: '');
    const BannerStyle style = BannerStyle(
      texts: {BannerKind.offline: own, BannerKind.wifiNoInternet: wifi},
      colors: {BannerKind.offline: Color(0xFF000001)},
    );
    expect(style.textOf(BannerKind.mobileNoInternet, 'en'), own);
    expect(style.textOf(BannerKind.wifiNoInternet, 'en'), wifi);
    expect(style.colorOf(BannerKind.wifiNoInternet), const Color(0xFF000001));
  });

  testWidgets('shows, retries, closes and slides away', (tester) async {
    await tester.pumpWidget(_app(style: _retryOnly));
    expect(find.text('No internet connection'), findsNothing);

    monitor.debugSet(_offline);
    await tester.pumpAndSettle();
    expect(find.text('No internet connection'), findsOneWidget);
    expect(tester.takeException(), isNull);

    source.calls.clear();
    await tester.tap(find.text('Retry'));
    await tester.tap(find.bySemanticsLabel('Dismiss'));
    expect(source.calls, ['checkNow', 'dismiss']);

    monitor.debugSet(const ConnectionInfo(reconnectCount: 1));
    await tester.pumpAndSettle();
    expect(find.text('No internet connection'), findsNothing);
  });

  testWidgets('"Retry" shows that it checks, and nothing moves', (
    tester,
  ) async {
    await tester.pumpWidget(_app(style: _retryOnly));
    monitor.debugSet(_offline);
    await tester.pumpAndSettle();
    final Finder box = find.ancestor(
      of: find.text('Retry'),
      matching: find.byType(ColoredBox),
    );
    final Rect before = tester.getRect(box.first);
    expect(find.text('Checking…'), findsNothing);
    monitor.debugSet(
      const ConnectionInfo(
        status: ConnectionStatus.disconnected,
        banner: BannerKind.offline,
        checking: true,
      ),
    );
    await tester.pump();
    expect(find.text('Checking…'), findsOneWidget);
    expect(
      find.bySemanticsLabel('No internet connection. Checking…'),
      findsOneWidget,
    );
    expect(tester.getRect(box.first), before);
    monitor.debugSet(_offline);
    await tester.pump();
    expect(find.text('Checking…'), findsNothing);
  });

  testWidgets('opens the settings that can fix it', (tester) async {
    const ConnectionInfo clock = ConnectionInfo(
      status: ConnectionStatus.disconnected,
      banner: BannerKind.wrongClock,
    );
    await tester.pumpWidget(_app());
    monitor.debugSet(clock);
    await tester.pumpAndSettle();
    expect(find.text('Retry'), findsNothing);
    source.calls.clear();
    await tester.tap(find.text('Settings'));
    expect(source.calls, ['settings wrongClock']);

    await tester.pumpWidget(
      _app(style: const BannerStyle(settingsButton: false)),
    );
    await tester.tap(find.text('Retry'));
    expect(source.calls.last, 'checkNow');
    expect(find.text('Settings'), findsNothing);
  });

  testWidgets('fades in place when the phone asks for less motion', (
    tester,
  ) async {
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    for (final features in const [
      FakeAccessibilityFeatures(reduceMotion: true),
      FakeAccessibilityFeatures(disableAnimations: true),
    ]) {
      tester.platformDispatcher.accessibilityFeaturesTestValue = features;
      await tester.pumpWidget(_app());
      monitor.debugSet(_offline);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
      final Finder title = find.text('No internet connection');
      final double early = tester.getTopLeft(title).dy;
      expect(
        find.ancestor(of: title, matching: find.byType(SlideTransition)),
        findsNothing,
      );
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(title).dy, early);
      monitor.debugSet(const ConnectionInfo());
      await tester.pumpAndSettle();
    }
  });

  testWidgets('sits at the top or the bottom, clear of bars and keyboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 40, bottom: 30);
    tester.view.viewPadding = const FakeViewPadding(top: 40, bottom: 30);
    addTearDown(tester.view.reset);
    final Finder retry = find.text('Settings');
    // The coloured box, and the words in it.
    Future<(Rect, Rect)> place(BannerStyle style) async {
      await tester.pumpWidget(_app(style: style));
      monitor.debugSet(_offline);
      await tester.pumpAndSettle();
      final Finder box = find.ancestor(
        of: retry,
        matching: find.byType(ColoredBox),
      );
      return (tester.getRect(box.first), tester.getRect(retry));
    }

    var (box, words) = await place(const BannerStyle());
    expect(box.top, 0);
    expect(words.top, greaterThan(40));

    const BannerStyle bottom = BannerStyle(position: BannerPosition.bottom);
    (box, words) = await place(bottom);
    expect(box.bottom, 800);
    expect(words.bottom, lessThan(770));
    final double height = box.height;

    const BannerStyle raised = BannerStyle(
      position: BannerPosition.bottom,
      bottomOffset: 80,
    );
    (box, _) = await place(raised);
    expect(box.bottom, 800 - 80 - 30);
    expect(box.height, height - 30);

    // The keyboard covers the app's bar and the phone's.
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    tester.view.padding = const FakeViewPadding(top: 40);
    for (final BannerStyle style in [bottom, raised]) {
      (box, _) = await place(style);
      expect(box.bottom, 500);
      expect(box.height, height - 30);
    }
  });

  testWidgets('slides in from the bottom edge', (tester) async {
    await tester.pumpWidget(
      _app(style: const BannerStyle(position: BannerPosition.bottom)),
    );
    monitor.debugSet(_offline);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final double early = tester.getTopLeft(find.text('Settings')).dy;
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Settings')).dy, lessThan(early));
  });

  testWidgets('Bangla, on a narrow phone with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(_app(locale: const Locale('bn')));
    monitor.debugSet(_offline);
    await tester.pumpAndSettle();
    expect(find.text('ইন্টারনেট সংযোগ নেই'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Arabic reads from the right, whatever way the app is laid out', (
    tester,
  ) async {
    for (final (String language, TextDirection direction) in [
      ('ar', TextDirection.rtl),
      ('hi', TextDirection.ltr),
      ('en', TextDirection.ltr),
    ]) {
      final BannerStyle style = BannerStyle(languageCode: language);
      await tester.pumpWidget(_app(style: style));
      monitor.debugSet(_offline);
      await tester.pumpAndSettle();
      final BannerText text = style.textOf(BannerKind.offline, 'en');
      for (final String words in [text.title, text.message]) {
        expect(tester.widget<Text>(find.text(words)).textDirection, direction);
      }
    }
  });

  testWidgets("MaterialApp's fallback text style stays out", (tester) async {
    Future<TextStyle> styleOf(String text, BannerStyle style) async {
      await tester.pumpWidget(
        MaterialApp(
          builder: ConnectionBanner.init(
            serverUrl: 'https://a.com',
            style: style,
          ),
          home: const SizedBox.expand(),
        ),
      );
      monitor.debugSet(_offline);
      await tester.pumpAndSettle();
      return tester
          .widget<RichText>(
            find.descendant(
              of: find.text(text),
              matching: find.byType(RichText),
            ),
          )
          .text
          .style!;
    }

    const BannerStyle plain = BannerStyle();
    final BannerText words = plain.textOf(BannerKind.offline, 'en');
    final TextStyle message = await styleOf(words.message, plain);
    expect(message.fontFamily, isNull);
    expect(message.fontWeight ?? FontWeight.w400, FontWeight.w400);
    expect(message.decoration, TextDecoration.none);
    final TextStyle title = await styleOf(words.title, plain);
    expect(title.fontFamily, isNull);
    expect(title.fontWeight, FontWeight.w600);

    const BannerStyle own = BannerStyle(
      textStyle: TextStyle(fontFamily: 'Own'),
    );
    expect((await styleOf(words.message, own)).fontFamily, 'Own');
  });

  testWidgets('one line of title, two of message, each with its own style', (
    tester,
  ) async {
    const BannerStyle style = BannerStyle(
      textStyle: TextStyle(fontFamily: 'Own'),
      titleStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
      messageStyle: TextStyle(fontFamily: 'Other'),
    );
    await tester.pumpWidget(_app(style: style));
    monitor.debugSet(_offline);
    await tester.pumpAndSettle();
    final BannerText words = style.textOf(BannerKind.offline, 'en');
    final Text title = tester.widget(find.text(words.title));
    expect(title.maxLines, 1);
    expect(title.style!.fontFamily, 'Own');
    expect(title.style!.fontSize, 18);
    expect(title.style!.fontWeight, FontWeight.w700);
    final Text message = tester.widget(find.text(words.message));
    expect(message.maxLines, 2);
    expect(message.style!.fontFamily, 'Other');
    expect(message.style!.fontSize, 12);
  });

  testWidgets('taps pass through where there is no banner', (tester) async {
    int taps = 0;
    await tester.pumpWidget(
      _app(
        home: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => taps++,
        ),
      ),
    );
    await tester.tapAt(const Offset(200, 5));
    expect(taps, 1);
    monitor.debugSet(_offline);
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(200, 5));
    expect(taps, 1);
    await tester.tapAt(const Offset(200, 400));
    expect(taps, 2);
  });

  testWidgets('RetryOnReconnect retries once per reconnect', (tester) async {
    int retries = 0;
    await tester.pumpWidget(
      _app(
        home: RetryOnReconnect(
          onRetry: () => retries++,
          child: const SizedBox(),
        ),
      ),
    );
    monitor.debugSet(_offline);
    expect(retries, 0);
    monitor.debugSet(const ConnectionInfo(reconnectCount: 1));
    monitor.debugSet(
      const ConnectionInfo(reconnectCount: 1, status: ConnectionStatus.slow),
    );
    expect(retries, 1);
  });

  test('WatchedHttpClient reports answers and failures', () async {
    final Uri url = Uri.parse('https://a.com');
    final client = WatchedHttpClient(
      MockClient((request) async => http.Response('', 500)),
    );
    await client.get(url);
    final broken = WatchedHttpClient(
      MockClient((request) => throw http.ClientException('no route')),
    );
    await expectLater(broken.get(url), throwsA(isA<http.ClientException>()));
    expect(source.calls, ['answer', 'failure']);
  });

  test('info from the native map', () {
    expect(
      ConnectionInfo.fromMap(const {
        'status': 'disconnected',
        'banner': 'offline',
        'reconnectCount': 0,
        'checking': false,
      }),
      _offline,
    );
    // Android sends true, iOS 1.
    expect(ConnectionInfo.fromMap(const {'checking': true}).checking, isTrue);
    expect(ConnectionInfo.fromMap(const {'checking': 1}).checking, isTrue);
    expect(ConnectionInfo.fromMap(const {'checking': 0}).checking, isFalse);
  });
}
