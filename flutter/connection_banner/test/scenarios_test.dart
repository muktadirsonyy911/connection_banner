import 'dart:convert';
import 'dart:io';

import 'package:connection_banner/connection_banner.dart';
import 'package:connection_banner/src/engine.dart';
import 'package:flutter_test/flutter_test.dart';

/// Runs spec/scenarios.json, the same file the Kotlin engine must pass.
void main() {
  final Map<String, Object?> spec =
      jsonDecode(File('../../spec/scenarios.json').readAsStringSync())
          as Map<String, Object?>;
  for (final Object? item in spec['scenarios']! as List<Object?>) {
    final Map<String, Object?> scenario = item! as Map<String, Object?>;
    test(scenario['name']!, () => _run(scenario));
  }

  test('origin of an address', () {
    expect(
      ConnectionEngine.originOf('https://a.com:8443/api/v1?x=1'),
      'https://a.com:8443',
    );
    expect(ConnectionEngine.originOf('a.com/api'), isNull);
    expect(ConnectionEngine.originOf(null), isNull);
  });
}

void _run(Map<String, Object?> scenario) {
  final Map<String, Object?> config =
      (scenario['config'] as Map<String, Object?>?) ?? const {};
  final _FakePlatform phone = _FakePlatform()..setWorld(scenario);
  final ConnectionEngine engine = ConnectionEngine(
    ConnectionConfig(
      serverUrl: config.containsKey('serverUrl')
          ? config['serverUrl'] as String?
          : 'https://api.example.com/v1/',
      showSlowBanner: config['showSlowBanner'] as bool? ?? true,
      signInPageCheck: config['signInPageCheck'] as bool? ?? true,
      hiddenBanners: {
        for (final name in config['hiddenBanners'] as List<Object?>? ?? [])
          BannerKind.values.firstWhere((kind) => kind.wireName == name),
      },
    ),
    phone,
    (_) {},
  )..check();

  int index = 0;
  for (final Object? item in scenario['steps']! as List<Object?>) {
    index++;
    final Map<String, Object?> step = item! as Map<String, Object?>;
    phone.setWorld(step);
    step.forEach((key, value) {
      switch (key) {
        case 'server' || 'internet' || 'secondInternet' || 'signInPage':
          break;
        case 'wait':
          phone.advance(value! as int);
        case 'network':
          engine.networkChanged(switch (value) {
            false => NetworkType.none,
            true => NetworkType.other,
            'wifi' => NetworkType.wifi,
            'mobile' => NetworkType.mobile,
            'vpn' => NetworkType.vpn,
            'app_blocked' => NetworkType.appBlocked,
            _ => fail('Unknown network $value'),
          });
        case 'background':
          engine.foregroundChanged(foreground: false);
        case 'foreground':
          engine.foregroundChanged(foreground: true);
        case 'apiAnswer':
          engine.apiAnswered(value! as int);
        case 'apiFailure':
          engine.apiFailed();
        case 'retry':
          engine.retry();
        case 'dismiss':
          engine.dismiss();
        case 'expect':
          (value! as Map<String, Object?>).forEach((name, want) {
            final Object? actual = switch (name) {
              'status' => engine.info.status.wireName,
              'banner' => engine.info.banner?.wireName,
              'reconnects' => engine.info.reconnectCount,
              'checks' => phone.serverChecks,
              'checking' => engine.info.checking,
              _ => fail('Unknown expectation $name'),
            };
            expect(actual, want, reason: 'step $index, $name');
          });
        default:
          fail('Unknown step $key');
      }
    });
  }
}

class _Task {
  _Task(this.at, this.action);

  final int at;
  final void Function() action;
}

class _FakePlatform implements EnginePlatform {
  int _now = 0;
  final List<_Task> _tasks = [];
  Map<String, Object?> _server = const {'status': 200, 'ms': 100};
  Map<String, Object?> _internet = const {'status': 204, 'ms': 100};
  Map<String, Object?>? _secondInternet;
  Map<String, Object?> _signInPage = const {'found': false, 'ms': 50};
  int serverChecks = 0;

  void setWorld(Map<String, Object?> step) {
    _server = step['server'] as Map<String, Object?>? ?? _server;
    _internet = step['internet'] as Map<String, Object?>? ?? _internet;
    _secondInternet =
        step['secondInternet'] as Map<String, Object?>? ?? _secondInternet;
    _signInPage = step['signInPage'] as Map<String, Object?>? ?? _signInPage;
  }

  void advance(int ms) {
    final int end = _now + ms;
    while (true) {
      _Task? next;
      for (final _Task task in _tasks) {
        if (task.at <= end && (next == null || task.at < next.at)) next = task;
      }
      if (next == null) break;
      _tasks.remove(next);
      _now = next.at;
      next.action();
    }
    _now = end;
  }

  @override
  int nowMs() => _now;

  @override
  double random() => 0.5;

  @override
  void Function() schedule(Duration delay, void Function() action) {
    final _Task task = _Task(_now + delay.inMilliseconds, action);
    _tasks.add(task);
    return () => _tasks.remove(task);
  }

  @override
  void findSignInPage(
    Set<String> urls,
    Duration timeout,
    void Function(bool found) callback,
  ) {
    if (_signInPage.containsKey('hang')) return;
    final bool found = _signInPage['found']! as bool;
    schedule(
      Duration(milliseconds: _signInPage['ms']! as int),
      () => callback(found),
    );
  }

  @override
  void head(String url, Duration timeout, void Function(ProbeAnswer) callback) {
    const ConnectionConfig defaults = ConnectionConfig();
    final Map<String, Object?> world;
    if (url == defaults.internetCheckUrl) {
      world = _internet;
    } else if (url == defaults.secondCheckUrl) {
      world = _secondInternet ?? _internet;
    } else {
      serverChecks++;
      world = _server;
    }
    if (world.containsKey('hang')) return;
    final ProbeAnswer answer = switch (world['fail']) {
      null => (status: world['status']! as int, failure: null),
      'tls' => (status: null, failure: ProbeFailure.interceptedTls),
      'date' => (status: null, failure: ProbeFailure.wrongDate),
      _ => (status: null, failure: ProbeFailure.none),
    };
    schedule(Duration(milliseconds: world['ms']! as int), () {
      callback(answer);
    });
  }
}
