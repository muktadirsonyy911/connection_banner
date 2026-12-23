import 'dart:collection';

import 'model.dart';

/// How one check request ended.
enum ProbeFailure { none, interceptedTls }

/// An HTTP status, or why there was none.
typedef ProbeAnswer = ({int? status, ProbeFailure? failure});

/// What the engine needs from the browser.
abstract interface class EnginePlatform {
  /// A clock that never goes back.
  int nowMs();

  /// Runs [action] after [delay]; the result cancels it.
  void Function() schedule(Duration delay, void Function() action);

  void head(String url, Duration timeout, void Function(ProbeAnswer) callback);
}

/// The Kotlin core's `ConnectionEngine`, in Dart for the web.
///
/// Its behaviour is fixed by spec/scenarios.json, which both engines must
/// pass: change the scenarios first, then both engines.
class ConnectionEngine {
  ConnectionEngine(this._config, this._platform, this._onInfo)
    : _server = originOf(_config.serverUrl);

  static const int _apiTimesKept = 5;
  static const int _apiTimesNeeded = 3;

  final ConnectionConfig _config;
  final EnginePlatform _platform;
  final void Function(ConnectionInfo) _onInfo;
  final String? _server;

  ConnectionStatus _status = ConnectionStatus.connected;
  int _reconnectCount = 0;
  bool _showBackOnline = false;
  bool _dismissed = false;

  ConnectionInfo info = const ConnectionInfo();

  bool _foreground = true;
  bool _checking = false;
  bool _checkAgain = false;

  /// Goes up on each network change: a check started before it is out of date.
  int _epoch = 0;

  /// False until the first check ends; until then only a real check may say
  /// "offline".
  bool _settled = false;

  int? _offlineSinceMs;
  void Function()? _cancelNextCheck;
  void Function()? _cancelBackOnline;

  /// How long the last real API answers took, most recent last.
  final Queue<int> _apiTimes = Queue<int>();

  void networkChanged({required bool hasNetwork}) {
    _epoch++;
    // Say "offline" the moment the network drops; the check confirms it.
    if (!hasNetwork && _settled) _apply(ConnectionStatus.disconnected);
    check();
  }

  void foregroundChanged({required bool foreground}) {
    if (_foreground == foreground) return;
    _foreground = foreground;
    foreground ? check() : _cancelNextCheck?.call();
  }

  /// An API call got no answer at all.
  void apiFailed() => check();

  /// The server answered an API call, with any status.
  void apiAnswered(int tookMs) {
    _apiTimes.addLast(tookMs);
    if (_apiTimes.length > _apiTimesKept) _apiTimes.removeFirst();
    // Recheck if we thought the server was out of reach, or if answers have
    // turned slow or quick again.
    if (!_status.isOnline ||
        (_status == ConnectionStatus.connected) == _apiSlow) {
      check();
    }
  }

  /// Hides the banner until the status changes.
  void dismiss() {
    _dismissed = true;
    _showBackOnline = false;
    _publish();
  }

  /// One check at a time; asking during a check runs one more after it.
  void check() {
    if (_checking) {
      _checkAgain = true;
      return;
    }
    _checking = true;
    _checkAgain = false;
    _cancelNextCheck?.call();
    final int startedAt = _epoch;
    _probe((status, latencyMs) {
      if (!status.isOnline && _status.isOnline) {
        // From fine to a problem: confirm once, so one lost packet doesn't
        // flash the banner.
        _probe((status, latencyMs) => _finish(status, latencyMs, startedAt));
      } else {
        _finish(status, latencyMs, startedAt);
      }
    });
  }

  void _finish(ConnectionStatus status, int latencyMs, int startedAt) {
    _checking = false;
    if (startedAt != _epoch) {
      _checkAgain = true; // The network changed meanwhile.
    } else {
      _apply(status.isOnline ? _speedOf(latencyMs) : status);
    }
    if (_checkAgain) {
      check();
      return;
    }
    _settled = true;
    _scheduleNext();
  }

  /// Leaving "slow" needs a clearly quick check, so the edge doesn't flap.
  ConnectionStatus _speedOf(int latencyMs) {
    final Duration limit = _status == ConnectionStatus.slow
        ? _config.recoverWithin
        : _config.slowAfter;
    return latencyMs > limit.inMilliseconds || _apiSlow
        ? ConnectionStatus.slow
        : ConnectionStatus.connected;
  }

  bool get _apiSlow {
    if (_apiTimes.length < _apiTimesNeeded) return false;
    final List<int> sorted = _apiTimes.toList()..sort();
    return sorted[sorted.length ~/ 2] > _config.apiSlowAfter.inMilliseconds;
  }

  void _scheduleNext() {
    _cancelNextCheck?.call();
    if (!_foreground) return;
    _cancelNextCheck = _platform.schedule(switch (_status) {
      ConnectionStatus.connected => _config.connectedInterval,
      ConnectionStatus.slow => _config.slowInterval,
      _ => _config.problemInterval,
    }, check);
  }

  void _apply(ConnectionStatus status) {
    final ConnectionStatus before = _status;
    if (status == before) return;
    _status = status;
    _dismissed = false;
    if (!before.isOnline && status.isOnline) {
      _reconnectCount++;
      final int? since = _offlineSinceMs;
      _offlineSinceMs = null;
      if (since != null &&
          _platform.nowMs() - since >
              _config.minOutageForBackOnline.inMilliseconds) {
        _showBackOnline = true;
        _cancelBackOnline?.call();
        _cancelBackOnline = _platform.schedule(_config.backOnlineDuration, () {
          _showBackOnline = false;
          _publish();
        });
      }
    } else if (!status.isOnline) {
      if (before.isOnline) _offlineSinceMs = _platform.nowMs();
      _cancelBackOnline?.call();
      _showBackOnline = false;
    }
    _publish();
  }

  void _publish() {
    final ConnectionInfo next = ConnectionInfo(
      status: _status,
      banner: _banner,
      reconnectCount: _reconnectCount,
    );
    if (next == info) return;
    info = next;
    _onInfo(next);
  }

  BannerKind? get _banner {
    if (_showBackOnline && _status.isOnline) return BannerKind.backOnline;
    if (_dismissed) return null;
    return switch (_status) {
      ConnectionStatus.connected => null,
      ConnectionStatus.slow => _config.showSlowBanner ? BannerKind.slow : null,
      ConnectionStatus.serverUnreachable => BannerKind.serverUnreachable,
      ConnectionStatus.captivePortal => BannerKind.captivePortal,
      ConnectionStatus.disconnected => BannerKind.offline,
    };
  }

  /// The app's server first; if it doesn't answer, the internet check tells
  /// why.
  void _probe(void Function(ConnectionStatus, int latencyMs) done) {
    final String? server = _server;
    if (server == null) {
      _probeInternet(ConnectionStatus.connected, done);
      return;
    }
    final int startedAt = _platform.nowMs();
    _head(server, (answer) {
      if (answer.status != null) {
        done(ConnectionStatus.connected, _platform.nowMs() - startedAt);
      } else {
        _probeInternet(ConnectionStatus.serverUnreachable, done);
      }
    });
  }

  void _probeInternet(
    ConnectionStatus whenWorking,
    void Function(ConnectionStatus, int latencyMs) done,
  ) {
    final int startedAt = _platform.nowMs();
    _head(_config.internetCheckUrl, (answer) {
      final ConnectionStatus result;
      if (answer.status == 204) {
        result = whenWorking;
      } else if (answer.status != null ||
          answer.failure == ProbeFailure.interceptedTls) {
        result = ConnectionStatus.captivePortal;
      } else {
        result = ConnectionStatus.disconnected;
      }
      done(result, _platform.nowMs() - startedAt);
    });
  }

  /// With a limit on the whole request: a stuck one must not stop the checks
  /// for good.
  void _head(String url, void Function(ProbeAnswer) callback) {
    bool answered = false;
    void Function()? cancelLimit;
    void answer(ProbeAnswer value) {
      if (answered) return;
      answered = true;
      cancelLimit?.call();
      callback(value);
    }

    cancelLimit = _platform.schedule(
      _config.probeTimeout * 2,
      () => answer((status: null, failure: ProbeFailure.none)),
    );
    _platform.head(url, _config.probeTimeout, answer);
  }

  /// `https://host:port` of [url], or null if it isn't an http(s) address.
  static String? originOf(String? url) => RegExp(
    r'^(https?://[^/?#\s]+)',
    caseSensitive: false,
  ).firstMatch(url?.trim() ?? '')?.group(0);
}
