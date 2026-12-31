import 'package:flutter/foundation.dart';

import 'model.dart';
import 'source.dart';

/// Watches the connection for the whole app. `ConnectionBanner` starts it;
/// call [start] yourself only to go without the banner.
class ConnectionMonitor extends ChangeNotifier
    implements ValueListenable<ConnectionInfo> {
  ConnectionMonitor._();

  static final ConnectionMonitor instance = ConnectionMonitor._();

  ConnectionInfo _value = const ConnectionInfo();
  bool _started = false;

  @override
  ConnectionInfo get value => _value;

  /// Starts watching. Later calls change nothing.
  void start(ConnectionConfig config) {
    if (_started) return;
    _started = true;
    ConnectionSource.instance.start(config, _set);
  }

  /// Checks the connection now (the banner's "Retry").
  void checkNow() => ConnectionSource.instance.checkNow();

  /// Opens the phone's settings page that can fix [kind] (the banner's
  /// "Settings"). Does nothing if there is none: see [BannerKind.hasSettings].
  void openSettings(BannerKind kind) =>
      ConnectionSource.instance.openSettings(kind);

  /// Hides the banner until the status changes.
  void dismissBanner() => ConnectionSource.instance.dismissBanner();

  /// Tell it that an API call got no answer because of the network.
  void reportNetworkFailure() =>
      ConnectionSource.instance.reportNetworkFailure();

  /// Tell it that the server answered an API call, with any HTTP status.
  void reportServerAnswered(Duration took) =>
      ConnectionSource.instance.reportServerAnswered(took);

  /// Sets the state by hand, for the app's own widget tests.
  @visibleForTesting
  void debugSet(ConnectionInfo info) => _set(info);

  void _set(ConnectionInfo info) {
    if (info == _value) return;
    _value = info;
    notifyListeners();
  }
}
