import 'dart:async';

import 'package:flutter/services.dart';

import 'model.dart';

/// Where the state comes from: the native core, or the Dart engine on web.
abstract class ConnectionSource {
  static ConnectionSource instance = NativeConnectionSource();

  void start(ConnectionConfig config, void Function(ConnectionInfo) onInfo);
  void checkNow();
  void openSettings(BannerKind kind);
  void dismissBanner();
  void reportNetworkFailure();
  void reportServerAnswered(Duration took);
}

/// The Kotlin Multiplatform core on Android and iOS.
class NativeConnectionSource implements ConnectionSource {
  static const MethodChannel _channel = MethodChannel('connection_banner');

  @override
  void start(ConnectionConfig config, void Function(ConnectionInfo) onInfo) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'state') {
        onInfo(ConnectionInfo.fromMap(call.arguments as Map<Object?, Object?>));
      }
    });
    _send('start', config.toMap());
  }

  @override
  void checkNow() => _send('checkNow');

  @override
  void openSettings(BannerKind kind) => _send('openSettings', kind.wireName);

  @override
  void dismissBanner() => _send('dismissBanner');

  @override
  void reportNetworkFailure() => _send('reportNetworkFailure');

  @override
  void reportServerAnswered(Duration took) =>
      _send('reportServerAnswered', took.inMilliseconds);

  static void _send(String method, [Object? arguments]) {
    unawaited(
      _channel
          .invokeMethod<void>(method, arguments)
          // Desktop, or a widget test: the app just stays "connected".
          .onError<MissingPluginException>((_, _) {}),
    );
  }
}
