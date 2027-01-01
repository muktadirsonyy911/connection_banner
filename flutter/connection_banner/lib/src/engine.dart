import 'dart:collection';
import 'dart:math' as math;

import 'model.dart';

/// How one check request ended.
enum ProbeFailure {
  none,
  interceptedTls,

  /// The certificate is out of its dates: for a well-known site, the device's
  /// clock is wrong.
  wrongDate,
}

/// An HTTP status, or why there was none.
typedef ProbeAnswer = ({int? status, ProbeFailure? failure});

/// What the device is joined to, which says nothing about whether it leads
/// anywhere.
enum NetworkType {
  none,
  wifi,
  mobile,
  vpn,

  /// There is one, but the user or the system keeps this app off it.
  appBlocked,
  other,
}

/// What the engine needs from the browser.
abstract interface class EnginePlatform {
  /// A clock that never goes back.
  int nowMs();

  /// From 0 to 1: spreads the checks of many devices.
  double random();

  /// Runs [action] after [delay]; the result cancels it.
  void Function() schedule(Duration delay, void Function() action);

  void head(String url, Duration timeout, void Function(ProbeAnswer) callback);

  /// Looks for a Wi-Fi sign-in page that blocks https, after [urls] got no
  /// answer. An answer may never come.
  void findSignInPage(
    Set<String> urls,
    Duration timeout,
    void Function(bool found) callback,
  );
}

typedef _Probe = ({ConnectionStatus status, int latencyMs, bool wrongClock});

/// The Kotlin core's `ConnectionEngine`, in Dart for the web.
///
/// Its behaviour is fixed by spec/scenarios.json, which both engines must
/// pass: change the scenarios first, then both engines.
class ConnectionEngine {
  ConnectionEngine(this._config, this._platform, this._onInfo)
    : _server = originOf(_config.serverUrl);

  static const int _apiTimesKept = 5;
  static const int _apiTimesNeeded = 3;
  static const Duration _serverDownLongest = Duration(seconds: 30);
  static const int _retryShownMs = 800;

  /// A gateway whose server is down (502 to 504), or a network that wants a
  /// sign-in (511).
  static const Set<int> _notTheServer = {502, 503, 504, 511};

  final ConnectionConfig _config;
  final EnginePlatform _platform;
  final void Function(ConnectionInfo) _onInfo;
  final String? _server;

  ConnectionStatus _status = ConnectionStatus.connected;
  int _reconnectCount = 0;

  NetworkType _network = NetworkType.other;

  /// Why there is no internet, while disconnected.
  BannerKind _offlineBanner = BannerKind.offline;
  bool _showBackOnline = false;
  bool _dismissed = false;

  ConnectionInfo info = const ConnectionInfo();

  bool _foreground = true;
  bool _checking = false;
  bool _checkAgain = false;

  /// When the user asked for the check that runs, or null.
  int? _retryAtMs;
  void Function()? _cancelRetryEnd;

  /// Goes up on each network change: a check started before it is out of date.
  int _epoch = 0;

  /// False until the first check ends; until then only a real check may say
  /// "offline".
  bool _settled = false;

  /// Checks in a row that found the server down.
  int _serverDownChecks = 0;

  int? _offlineSinceMs;
  void Function()? _cancelNextCheck;
  void Function()? _cancelBackOnline;

  /// How long the last real API answers took, most recent last.
  final Queue<int> _apiTimes = Queue<int>();

  void networkChanged(NetworkType network) {
    _epoch++;
    _network = network;
    _serverDownChecks = 0;
    // Say "offline" the moment the network drops; the check confirms it.
    if (network == NetworkType.none && _settled) {
      _apply(ConnectionStatus.disconnected);
    }
    check();
  }

  void foregroundChanged({required bool foreground}) {
    if (_foreground == foreground) return;
    _foreground = foreground;
    _serverDownChecks = 0;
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

  /// Hides the banner until the status changes, or the network does while
  /// offline.
  void dismiss() {
    _dismissed = true;
    _showBackOnline = false;
    _publish();
  }

  /// The user asks for a check, and sees that it runs.
  void retry() {
    if (!_foreground) return;
    _cancelRetryEnd?.call();
    _retryAtMs = _platform.nowMs();
    _publish();
    check();
  }

  /// A check can fail in a few ms: "Checking…" stays long enough to be seen.
  void _endRetry() {
    final int? since = _retryAtMs;
    if (since == null) return;
    final int left = _status.isOnline
        ? 0
        : since + _retryShownMs - _platform.nowMs();
    _cancelRetryEnd?.call();
    if (left > 0) {
      _cancelRetryEnd = _platform.schedule(
        Duration(milliseconds: left),
        _endRetry,
      );
    } else {
      _retryAtMs = null;
      _publish();
    }
  }

  /// One check at a time; asking during a check runs one more after it.
  void check() {
    if (!_foreground) return; // Coming to the foreground checks again.
    if (_checking) {
      _checkAgain = true;
      return;
    }
    _checking = true;
    _checkAgain = false;
    _cancelNextCheck?.call();
    final int startedAt = _epoch;
    final int startedAtMs = _platform.nowMs();
    _probe((first) {
      final bool quick =
          _platform.nowMs() - startedAtMs < _config.probeTimeout.inMilliseconds;
      if (!first.status.isOnline && _status.isOnline && quick) {
        // From fine to a problem: confirm once, so one lost packet doesn't
        // flash the banner. A long wait is proof enough.
        _probe((second) => _finish(second, startedAt));
      } else {
        _finish(first, startedAt);
      }
    });
  }

  void _finish(_Probe probe, int startedAt) {
    _checking = false;
    if (startedAt != _epoch) {
      _checkAgain = true; // The network changed meanwhile.
    } else {
      switch (probe.status) {
        case _ when probe.status.isOnline:
          _apply(_speedOf(probe.latencyMs));
        case _ when probe.wrongClock:
          _apply(ConnectionStatus.disconnected, offline: BannerKind.wrongClock);
        // Only Wi-Fi has sign-in pages. On mobile data it is the operator (no
        // data left), or a bad signal.
        case ConnectionStatus.captivePortal
            when _network == NetworkType.mobile || _network == NetworkType.vpn:
          _apply(ConnectionStatus.disconnected);
        case final ConnectionStatus status:
          _apply(status);
      }
    }
    if (_checkAgain) {
      check();
      return;
    }
    _settled = true;
    _endRetry();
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
      ConnectionStatus.serverUnreachable => _serverDownDelay(),
      _ => _config.problemInterval,
    }, check);
  }

  /// Longer each time, and not the same on every device: a server that
  /// struggles must not get all its users at once.
  Duration _serverDownDelay() {
    final int first = _config.problemInterval.inMilliseconds;
    final int longest = math.max(first, _serverDownLongest.inMilliseconds);
    final double delay = math.min(
      first * math.pow(1.5, math.min(_serverDownChecks++, 20)).toDouble(),
      longest.toDouble(),
    );
    return Duration(
      milliseconds: (delay * (0.8 + 0.4 * _platform.random())).toInt(),
    );
  }

  /// [offline] is the banner if [status] is disconnected; null goes by the
  /// network.
  void _apply(ConnectionStatus status, {BannerKind? offline}) {
    final ConnectionStatus before = _status;
    final BannerKind reason = status == ConnectionStatus.disconnected
        ? offline ?? _bannerWithoutInternet
        : _offlineBanner;
    if (status == before && reason == _offlineBanner) return;
    _offlineBanner = reason;
    if (status != before) _serverDownChecks = 0;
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
      checking: _retryAtMs != null && !_status.isOnline,
    );
    if (next == info) return;
    info = next;
    _onInfo(next);
  }

  BannerKind? get _banner {
    final Set<BannerKind> hidden = _config.hiddenBanners;
    if (_showBackOnline &&
        _status.isOnline &&
        !hidden.contains(BannerKind.backOnline)) {
      return BannerKind.backOnline;
    }
    if (_dismissed) return null;
    final BannerKind? banner = switch (_status) {
      ConnectionStatus.connected => null,
      ConnectionStatus.slow => _config.showSlowBanner ? BannerKind.slow : null,
      ConnectionStatus.serverUnreachable => BannerKind.serverUnreachable,
      ConnectionStatus.captivePortal => BannerKind.captivePortal,
      ConnectionStatus.disconnected => _offlineBanner,
    };
    return hidden.contains(banner) ? null : banner;
  }

  BannerKind get _bannerWithoutInternet => switch (_network) {
    NetworkType.mobile => BannerKind.mobileNoInternet,
    NetworkType.wifi => BannerKind.wifiNoInternet,
    NetworkType.vpn => BannerKind.vpnNoInternet,
    NetworkType.appBlocked => BannerKind.appBlocked,
    NetworkType.none || NetworkType.other => BannerKind.offline,
  };

  /// The app's server first. If it doesn't answer, or takes long to, the
  /// internet check tells why.
  void _probe(void Function(_Probe) done) {
    final String? server = _server;
    if (server == null) {
      _probeInternet(ConnectionStatus.connected, done);
      return;
    }
    final int startedAt = _platform.nowMs();
    bool finished = false;
    bool serverFailed = false;
    bool asked = false;
    _Probe? internet;

    void finishIfKnown() {
      final _Probe? result = internet;
      if (result == null || finished || !serverFailed) return;
      finished = true;
      done(result);
    }

    void askInternet() {
      if (asked || finished) return;
      asked = true;
      _probeInternet(ConnectionStatus.serverUnreachable, (result) {
        internet = result;
        finishIfKnown();
      });
    }

    final void Function() cancelEarlyAsk = _platform.schedule(
      _config.slowAfter,
      askInternet,
    );
    _head(server, (answer) {
      cancelEarlyAsk();
      final int? code = answer.status;
      final _Probe connected = (
        status: ConnectionStatus.connected,
        latencyMs: _platform.nowMs() - startedAt,
        wrongClock: false,
      );
      if (code == null || _notTheServer.contains(code)) {
        serverFailed = true;
        askInternet();
        finishIfKnown();
        return;
      }
      finished = true;
      if (code >= 300 &&
          code < 400 &&
          server.toLowerCase().startsWith('http:')) {
        // Without https a sign-in page can answer for the server.
        _probeInternet(
          ConnectionStatus.connected,
          (result) => done(
            result.status == ConnectionStatus.captivePortal
                ? result
                : connected,
          ),
        );
      } else {
        done(connected);
      }
    });
  }

  /// Asks two well-known addresses at once, as one of them may be blocked.
  void _probeInternet(
    ConnectionStatus whenWorking,
    void Function(_Probe) done,
  ) {
    final int startedAt = _platform.nowMs();
    final Set<String> urls = {
      _config.internetCheckUrl,
      ?_config.secondCheckUrl,
    };
    // With no data left, some operators keep a few sites open: one answer is
    // not enough when the app's server is out of reach too.
    final int needed =
        whenWorking == ConnectionStatus.serverUnreachable &&
            _network == NetworkType.mobile
        ? urls.length
        : 1;
    final List<ProbeAnswer> answers = [];
    bool finished = false;
    void finish(ConnectionStatus status, {bool wrongClock = false}) {
      finished = true;
      done((
        status: status,
        latencyMs: _platform.nowMs() - startedAt,
        wrongClock: wrongClock,
      ));
    }

    for (final String url in urls) {
      _head(url, (answer) {
        if (finished) return;
        answers.add(answer);
        final int working = answers.where((a) => a.status == 204).length;
        if (working >= needed) {
          finish(whenWorking);
        } else if (answers.length < urls.length) {
          return;
        } else if (working > 0) {
          finish(ConnectionStatus.disconnected);
        } else if (answers.any(
          (a) => a.status != null || a.failure == ProbeFailure.interceptedTls,
        )) {
          finish(ConnectionStatus.captivePortal);
        } else if (answers.any((a) => a.failure == ProbeFailure.wrongDate)) {
          finish(ConnectionStatus.disconnected, wrongClock: true);
        } else if (_network == NetworkType.wifi && _config.signInPageCheck) {
          _findSignInPage(
            urls,
            (found) => finish(
              found
                  ? ConnectionStatus.captivePortal
                  : ConnectionStatus.disconnected,
            ),
          );
        } else {
          finish(ConnectionStatus.disconnected);
        }
      });
    }
  }

  /// With a limit on the whole request: a stuck one must not stop the checks
  /// for good.
  void _head(String url, void Function(ProbeAnswer) callback) =>
      _withLimit<ProbeAnswer>(
        _config.probeTimeout * 2,
        (status: null, failure: ProbeFailure.none),
        callback,
        (answer) => _platform.head(url, _config.probeTimeout, answer),
      );

  void _findSignInPage(Set<String> urls, void Function(bool) callback) =>
      _withLimit<bool>(
        _config.probeTimeout,
        false,
        callback,
        (answer) =>
            _platform.findSignInPage(urls, _config.probeTimeout, answer),
      );

  /// Passes on the first answer, or [otherwise] if none came within [limit].
  void _withLimit<T>(
    Duration limit,
    T otherwise,
    void Function(T) callback,
    void Function(void Function(T)) ask,
  ) {
    bool answered = false;
    void Function()? cancelLimit;
    void answer(T value) {
      if (answered) return;
      answered = true;
      cancelLimit?.call();
      callback(value);
    }

    cancelLimit = _platform.schedule(limit, () => answer(otherwise));
    ask(answer);
  }

  /// `https://host:port` of [url], or null if it isn't an http(s) address.
  static String? originOf(String? url) => RegExp(
    r'^(https?://[^/?#\s]+)',
    caseSensitive: false,
  ).firstMatch(url?.trim() ?? '')?.group(0);
}
