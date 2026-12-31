import 'package:connection_banner/connection_banner.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

// With the phone's own code, which the tests in test/ replace: what it sends
// must arrive in Dart as it was meant. Needs a phone, emulator or simulator
// that is online: flutter test integration_test
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  // The phone may turn accessibility on in the middle of the test, which the
  // test framework takes for a handle that the test forgot to dispose.
  WidgetsBinding.instance.platformDispatcher.onSemanticsEnabledChanged = null;

  testWidgets('a server that is down shows its banner, and "Retry" checks', (
    tester,
  ) async {
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFFFFFFFF),
        builder: ConnectionBanner.init(
          serverUrl: 'https://localhost:9', // Nothing answers there.
          style: const BannerStyle(languageCode: 'en'),
        ),
      ),
    );

    Future<void> waitFor(Finder finder, {bool gone = false}) async {
      final Stopwatch watch = Stopwatch()..start();
      while (finder.evaluate().isEmpty != gone) {
        if (watch.elapsed > const Duration(seconds: 90)) {
          fail('$finder: ${ConnectionMonitor.instance.value}');
        }
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await waitFor(find.text("Can't reach the server"));
    await tester.pump(const Duration(milliseconds: 600)); // It slides in.
    expect(find.text('Checking…'), findsNothing);

    // Written down as it comes: a slow machine may draw no frame in the moment
    // that "Checking…" shows.
    final List<bool> checking = [];
    void note() => checking.add(ConnectionMonitor.instance.value.checking);
    ConnectionMonitor.instance.addListener(note);
    addTearDown(() => ConnectionMonitor.instance.removeListener(note));
    await tester.tap(find.text('Retry'));
    final Stopwatch watch = Stopwatch()..start();
    while (checking.length < 2 && watch.elapsed < const Duration(seconds: 40)) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(checking, [true, false]);
    expect(
      ConnectionMonitor.instance.value.status,
      ConnectionStatus.serverUnreachable,
    );
  });
}
