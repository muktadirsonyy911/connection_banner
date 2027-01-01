import 'package:flutter/foundation.dart';

/// What the app can reach right now.
enum ConnectionStatus {
  /// The server answers quickly.
  connected('connected'),

  /// The server answers, but slowly.
  slow('slow'),

  /// The internet works, but the app's server doesn't answer.
  serverUnreachable('server_unreachable'),

  /// Joined to a Wi-Fi network that needs a sign-in page first.
  captivePortal('captive_portal'),

  /// No internet at all: no network, or one that goes nowhere.
  disconnected('disconnected');

  const ConnectionStatus(this.wireName);

  /// The name every platform's code uses for it.
  final String wireName;

  /// Whether API calls can get through.
  bool get isOnline => this == connected || this == slow;
}

/// What the banner says.
enum BannerKind {
  /// Joined to no network.
  offline('offline', canRetry: true),

  /// Mobile data is on but leads nowhere: often no data left, or a weak
  /// signal.
  mobileNoInternet('mobile_no_internet', canRetry: true),

  /// Joined to a Wi-Fi network that has no internet itself.
  wifiNoInternet('wifi_no_internet', canRetry: true),

  /// Connected through a VPN that leads nowhere.
  vpnNoInternet('vpn_no_internet', canRetry: true),

  /// The user or the system keeps this app off the network.
  appBlocked('app_blocked', canRetry: true),

  /// The phone's date or time is wrong, so no secure connection works.
  wrongClock('wrong_clock', canRetry: true),
  serverUnreachable('server_unreachable', canRetry: true),
  captivePortal('captive_portal', canRetry: true),
  slow('slow', canRetry: false),

  /// Shown briefly after an outage the user could have noticed.
  backOnline('back_online', canRetry: false);

  const BannerKind(this.wireName, {required this.canRetry});

  /// The name every platform's code uses for it.
  final String wireName;

  /// Whether a check by hand makes sense.
  final bool canRetry;

  /// Whether this phone has a settings page that can fix it, for
  /// `ConnectionMonitor.openSettings`. An iPhone app can open only its own page.
  bool get hasSettings =>
      !kIsWeb &&
      switch (defaultTargetPlatform) {
        TargetPlatform.android => switch (this) {
          offline ||
          wifiNoInternet ||
          vpnNoInternet ||
          appBlocked ||
          wrongClock ||
          captivePortal => true,
          _ => false,
        },
        TargetPlatform.iOS => this == appBlocked,
        _ => false,
      };
}

/// The connection right now. (Not `ConnectionState`: Flutter has one already.)
@immutable
class ConnectionInfo {
  const ConnectionInfo({
    this.status = ConnectionStatus.connected,
    this.banner,
    this.reconnectCount = 0,
    this.checking = false,
  });

  /// From the native side's map.
  factory ConnectionInfo.fromMap(Map<Object?, Object?> map) => ConnectionInfo(
    status: ConnectionStatus.values.firstWhere(
      (s) => s.wireName == map['status'],
      orElse: () => ConnectionStatus.connected,
    ),
    banner: BannerKind.values
        .where((b) => b.wireName == map['banner'])
        .firstOrNull,
    reconnectCount: (map['reconnectCount'] as num?)?.toInt() ?? 0,
    // Kotlin's true arrives from iOS as the number 1.
    checking: map['checking'] == true || map['checking'] == 1,
  );

  final ConnectionStatus status;

  /// The banner to show now, or null for none.
  final BannerKind? banner;

  /// Goes up by one each time the app gets back online.
  final int reconnectCount;

  /// True while a check asked for with `ConnectionMonitor.checkNow` (the
  /// banner's "Retry") runs, as long as the app is not online.
  final bool checking;

  @override
  bool operator ==(Object other) =>
      other is ConnectionInfo &&
      other.status == status &&
      other.banner == banner &&
      other.reconnectCount == reconnectCount &&
      other.checking == checking;

  @override
  int get hashCode => Object.hash(status, banner, reconnectCount, checking);

  @override
  String toString() =>
      'ConnectionInfo(${status.name}, banner: ${banner?.name}, '
      'reconnects: $reconnectCount${checking ? ', checking' : ''})';
}

/// What to check and how often. The defaults suit most apps; only [serverUrl]
/// needs setting. Without it only the internet is checked, so
/// [ConnectionStatus.serverUnreachable] is never reported.
@immutable
class ConnectionConfig {
  const ConnectionConfig({
    this.serverUrl,
    this.internetCheckUrl = 'https://www.gstatic.com/generate_204',
    this.secondCheckUrl = 'https://cp.cloudflare.com/generate_204',
    this.signInPageCheck = true,
    this.probeTimeout = const Duration(seconds: 6),
    this.connectedInterval = const Duration(seconds: 45),
    this.slowInterval = const Duration(seconds: 20),
    this.problemInterval = const Duration(seconds: 5),
    this.slowAfter = const Duration(milliseconds: 2500),
    this.recoverWithin = const Duration(milliseconds: 1200),
    this.apiSlowAfter = const Duration(seconds: 6),
    this.showSlowBanner = true,
    this.hiddenBanners = const {},
    this.backOnlineDuration = const Duration(milliseconds: 2500),
    this.minOutageForBackOnline = const Duration(seconds: 2),
  });

  final String? serverUrl;

  /// Must answer 204 when the internet works.
  final String internetCheckUrl;

  /// Asked together with [internetCheckUrl], for networks where one of the two
  /// is blocked. Must answer 204 too. Null asks only the first.
  final String? secondCheckUrl;

  /// Some hotspots block https until the user signs in, which looks like "no
  /// internet". When the https checks get no answer on Wi-Fi, this finds such a
  /// sign-in page: on Android by asking the system, on iOS with the same
  /// addresses over plain http. That request is not encrypted; it carries
  /// nothing about the app or the user. No effect on the web.
  final bool signInPageCheck;

  /// How long one step of a check (connect, or read) may take.
  final Duration probeTimeout;

  /// Time between checks while connected, slow, or in trouble. While the
  /// server stays down the last one grows, to at most 30 s.
  final Duration connectedInterval;
  final Duration slowInterval;
  final Duration problemInterval;

  /// A check slower than [slowAfter] means "slow"; one within
  /// [recoverWithin] ends it.
  final Duration slowAfter;
  final Duration recoverWithin;

  /// "Slow" too when the median of the last API answers is above this.
  final Duration apiSlowAfter;

  /// Whether a slow connection shows a banner.
  final bool showSlowBanner;

  /// Banners never to show, such as [BannerKind.backOnline]. Each is hidden on
  /// its own, and the status still tells what is wrong.
  final Set<BannerKind> hiddenBanners;

  /// How long "Back online" stays, and how long an outage must last for it.
  final Duration backOnlineDuration;
  final Duration minOutageForBackOnline;

  /// For the native side.
  Map<String, Object?> toMap() => {
    'serverUrl': serverUrl,
    'internetCheckUrl': internetCheckUrl,
    'secondCheckUrl': secondCheckUrl,
    'signInPageCheck': signInPageCheck,
    'probeTimeoutMs': probeTimeout.inMilliseconds,
    'connectedIntervalMs': connectedInterval.inMilliseconds,
    'slowIntervalMs': slowInterval.inMilliseconds,
    'problemIntervalMs': problemInterval.inMilliseconds,
    'slowAfterMs': slowAfter.inMilliseconds,
    'recoverWithinMs': recoverWithin.inMilliseconds,
    'apiSlowAfterMs': apiSlowAfter.inMilliseconds,
    'showSlowBanner': showSlowBanner,
    'hiddenBanners': [for (final kind in hiddenBanners) kind.wireName],
    'backOnlineDurationMs': backOnlineDuration.inMilliseconds,
    'minOutageForBackOnlineMs': minOutageForBackOnline.inMilliseconds,
  };
}
