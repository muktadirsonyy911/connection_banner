# connection_banner

Tells your users why they are offline: no internet, a captive portal (Wi-Fi sign-in), a slow connection or a
server that is down. Loads failed screens again when the connection is back.
Android, iOS and web.

<img src="https://raw.githubusercontent.com/muktadirsonyy911/connection_banner/main/docs/demo.gif" width="720" alt="An iPhone and an Android phone going through the ten banners, one after another">

Ten situations, each with its own message, and the same on iPhone and Android. [Watch as a video](https://github.com/muktadirsonyy911/connection_banner/blob/main/docs/demo.mp4)

<sub>Recorded with the Flutter package on an iPhone simulator and an Android emulator. The demo app sets each state itself.</sub>

## Start

```bash
flutter pub add connection_banner
```

Add the `builder` line to your app, with the address of your own server:

```dart
import 'package:connection_banner/connection_banner.dart';

MaterialApp(
  builder: ConnectionBanner.init(serverUrl: 'https://api.example.com'),
  home: const HomeScreen(),
)
```

It needs Flutter 3.35, Android 7 and iOS 15. If the iOS build asks for it, set the deployment target to
15.0 in Xcode.

That's all: no permissions to add and no native code to write. Turn on airplane mode to see the
banner. It works with `MaterialApp.router`, `CupertinoApp` and `WidgetsApp` too.

If the app has a `builder` already, put the widget in it:

```dart
MaterialApp.router(
  routerConfig: router,
  builder: (context, child) => ConnectionBanner(
    config: const ConnectionConfig(serverUrl: 'https://api.example.com'),
    child: child!,
  ),
)
```

## What it tells apart

<img src="https://raw.githubusercontent.com/muktadirsonyy911/connection_banner/main/docs/banners.png" width="390" alt="The ten banners: no connection, mobile data, Wi-Fi or VPN without internet, data off for the app, wrong clock, server unreachable, Wi-Fi sign-in, slow, back online">

<sub>As on Android. On an iPhone only "Data is off for this app" has "Settings"; the others have "Retry".</sub>

| Status | Banner | Meaning |
|---|---|---|
| `connected` | | The server answers quickly |
| `slow` | `slow` | The server answers, but slowly |
| `serverUnreachable` | `serverUnreachable` | The internet works, but your server doesn't answer |
| `captivePortal` | `captivePortal` | The Wi-Fi needs a sign-in page first |
| `disconnected` | `offline` | The phone has no network |
| `disconnected` | `mobileNoInternet` | Mobile data is on but has no internet: often no data left, or a weak signal |
| `disconnected` | `wifiNoInternet` | Wi-Fi is connected but has no internet |
| `disconnected` | `vpnNoInternet` | A VPN is on but has no internet |
| `disconnected` | `appBlocked` | The user or the system keeps this app off the network |
| `disconnected` | `wrongClock` | The phone's date or time is wrong, so no secure connection works |

A phone can't tell an app how much data is left, so the mobile data banner asks the user to check it.

It checks your server with a light `HEAD` request: every 45 s while all is well, every 5 s during a
problem (slowly rarer, up to 30 s, while your server stays down), never in the background. If your
server doesn't answer, it asks Google's and Cloudflare's connectivity checks, to tell "server down"
from "no internet". The phone's own network events and your API calls make it react at once.

Give it an `https` address: without it, a Wi-Fi sign-in page can pass for your server. An error page
counts as an answer, except 502, 503 and 504: those come from a gateway whose server is down.

Some hotspots block `https` until the user signs in, which looks like "no internet". So if the `https`
checks get no answer on Wi-Fi, the package asks Android whether it found a sign-in page. On an iPhone it asks the same two
addresses once more over plain `http`. That request is not encrypted, and carries nothing about your app or
its user. It needs no change in `Info.plist`. To turn this off, set `signInPageCheck` to false in
`ConnectionConfig`. (From version 1.2.0.)

## Optional

Three small additions, each made once, cover a whole app. The
[example](https://pub.dev/packages/connection_banner/example) has them all in one file.

**React at once when an API call fails**, instead of at the next check. Add it where the app makes
its client:

```dart
dio.interceptors.add(ConnectionInterceptor()); // Dio: package connection_banner_dio
final client = WatchedHttpClient();            // package http
```

Use these only for calls to your own server. Another site being down says nothing about yours.

**Load failed screens again after a reconnect.** Put `RetryOnReconnect` inside the error widget your
screens share, and all of them do it:

```dart
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => RetryOnReconnect(
    onRetry: onRetry,
    child: TextButton(onPressed: onRetry, child: const Text('Try again')),
  );
}
```

**Say why a call failed**, from the status:

```dart
final message = switch (ConnectionMonitor.instance.value.status) {
  ConnectionStatus.disconnected => 'You are offline',
  ConnectionStatus.serverUnreachable => 'Our server is down',
  ConnectionStatus.captivePortal => 'Sign in to this Wi-Fi first',
  _ => 'Something went wrong',
};
```

`ConnectionMonitor.instance` is a `ValueListenable`: a `ValueListenableBuilder` follows it.

**Change the look and the words.** English, Bangla, Hindi, Arabic and Spanish are built
in and follow the app's language.

```dart
ConnectionBanner.init(
  serverUrl: 'https://api.example.com',
  style: const BannerStyle(
    textStyle: TextStyle(fontFamily: 'Inter'), // all the text
    titleStyle: TextStyle(fontSize: 15),       // only the title and "Retry"
    messageStyle: TextStyle(fontSize: 13),     // only the message
    colors: {BannerKind.offline: Color(0xFF111827)},
    texts: {
      BannerKind.offline: (title: 'You are offline', message: 'Check your connection.'),
    },
  ),
)
```

The title takes one line and the message up to two, so keep your own words short.

Your words and colour for `offline` also serve every other reason for no internet, until you set
their own. To draw your own banner, pass `bannerBuilder: (context, kind) => ...`.

**Move it to the bottom**, above the app's own bottom bar if it has one:

```dart
style: const BannerStyle(
  position: BannerPosition.bottom,
  bottomOffset: 80, // the height of a Material 3 NavigationBar; leave it out without a bar
)
```

At the bottom it moves above the keyboard while that is open.

**The "Settings" button.** If the phone's settings can fix the problem, the button opens the right page
in place of "Retry", and the connection is checked again when the user comes back. On Android these are
`offline`, `wifiNoInternet`, `vpnNoInternet`, `appBlocked`, `wrongClock` and `captivePortal`. On an iPhone
it is only `appBlocked`, as iOS lets an app open only its own page. For "Retry" everywhere:
`BannerStyle(settingsButton: false)`. From your own banner or screen, call
`ConnectionMonitor.instance.openSettings(kind)` where `kind.hasSettings` is true.

After a tap on "Retry" the banner says "Checking…" until the check ends. For your own banner, that is
`ConnectionMonitor.instance.value.checking`.

**Change the times, limits and check addresses** with `config`, in place of `serverUrl`:

```dart
ConnectionBanner.init(
  config: const ConnectionConfig(
    serverUrl: 'https://api.example.com',
    connectedInterval: Duration(minutes: 2),
    hiddenBanners: {BannerKind.slow, BannerKind.backOnline}, // never shown
  ),
)
```

## Payments and other writes

The package never sends your app's requests again by itself, neither a read nor a write. The add-ons for API calls
only watch them. After a reconnect it runs the code you gave to `RetryOnReconnect`, and nothing else.

- Give it code that loads a screen, not code that pays, orders or saves. If your screens share an `ErrorView` with
  `RetryOnReconnect` inside, don't use that one for a failed payment: its `onRetry` runs without a tap.
- A payment that timed out may still have gone through: perhaps only the answer was lost. Ask your server
  for its status before you offer "Pay again".
- Send an idempotency key with each payment, so that your server can ignore a repeat. Create it once, save it
  before the request goes out, and use the same key for every retry: with a new key it is a second payment.
- Your HTTP client may have retries of its own. Check its settings.

## Good to know

- If the user has turned animations down on the phone, the banner fades in place.
- Only the server's address is checked, not a path in it.
- On the web the browser hides the answer's status and the kind of network, so a Wi-Fi sign-in page,
  or Wi-Fi without internet, shows as "no internet".
- On desktop the status stays `connected`.

Android, iOS and React Native: https://github.com/muktadirsonyy911/connection_banner

## Author

Created and maintained by [Muktadir Sony](https://muktadirsony.vercel.app).
