import 'dart:async';
import 'dart:js_interop';
import 'dart:math' as math;

import 'package:flutter_web_plugins/flutter_web_plugins.dart';
import 'package:web/web.dart' as web;

import 'src/engine.dart';
import 'src/model.dart';
import 'src/source.dart';

/// The web side: the Dart engine on the browser's own events and `fetch`.
class ConnectionBannerWeb implements ConnectionSource {
  static void registerWith(Registrar registrar) {
    ConnectionSource.instance = ConnectionBannerWeb();
  }

  ConnectionEngine? _engine;

  @override
  void start(ConnectionConfig config, void Function(ConnectionInfo) onInfo) {
    final ConnectionEngine engine = ConnectionEngine(
      config,
      _BrowserPlatform({config.internetCheckUrl, ?config.secondCheckUrl}),
      onInfo,
    );
    _engine = engine;
    void on(web.EventTarget target, String event, void Function() action) =>
        target.addEventListener(event, ((web.Event _) => action()).toJS);
    // Browsers don't say which kind of network it is.
    on(web.window, 'online', () => engine.networkChanged(NetworkType.other));
    on(web.window, 'offline', () => engine.networkChanged(NetworkType.none));
    on(
      web.document,
      'visibilitychange',
      () => engine.foregroundChanged(foreground: !web.document.hidden),
    );
    engine.check();
  }

  @override
  void checkNow() => _engine?.retry();

  @override
  void openSettings(BannerKind kind) {} // A page can't open them.

  @override
  void dismissBanner() => _engine?.dismiss();

  @override
  void reportNetworkFailure() => _engine?.apiFailed();

  @override
  void reportServerAnswered(Duration took) =>
      _engine?.apiAnswered(took.inMilliseconds);
}

class _BrowserPlatform implements EnginePlatform {
  _BrowserPlatform(this._internetCheckUrls);

  final Set<String> _internetCheckUrls;
  final math.Random _random = math.Random();
  final Stopwatch _clock = Stopwatch()..start();

  @override
  int nowMs() => _clock.elapsedMilliseconds;

  @override
  double random() => _random.nextDouble();

  @override
  void Function() schedule(Duration delay, void Function() action) =>
      Timer(delay, action).cancel;

  @override
  void head(
    String url,
    Duration timeout,
    void Function(ProbeAnswer) callback,
  ) => unawaited(_head(url, timeout).then(callback));

  /// A page on https may not ask over plain http.
  @override
  void findSignInPage(
    Set<String> urls,
    Duration timeout,
    void Function(bool found) callback,
  ) => callback(false);

  /// "no-cors" reaches any server, but the browser hides the status. So any
  /// answer counts as the right one, and a sign-in page can't be told from no
  /// internet.
  Future<ProbeAnswer> _head(String url, Duration timeout) async {
    final web.AbortController abort = web.AbortController();
    final Timer limit = Timer(timeout, () => abort.abort());
    try {
      await web.window
          .fetch(
            url.toJS,
            web.RequestInit(
              method: 'HEAD',
              mode: 'no-cors',
              cache: 'no-store',
              credentials: 'omit',
              signal: abort.signal,
            ),
          )
          .toDart;
      return (
        status: _internetCheckUrls.contains(url) ? 204 : 200,
        failure: null,
      );
    } catch (_) {
      return (status: null, failure: ProbeFailure.none);
    } finally {
      limit.cancel();
    }
  }
}
