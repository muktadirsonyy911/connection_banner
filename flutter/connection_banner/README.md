# connection_banner

Tells the user what is wrong with the connection, and loads failed screens again when it is back.
Android, iOS and web.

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

| Status | Meaning |
|---|---|
| `connected` | The server answers quickly |
| `slow` | The server answers, but slowly |
| `server_unreachable` | The internet works, but your server doesn't answer |
| `captive_portal` | The Wi-Fi needs a sign-in page first |
| `disconnected` | No internet |

It checks your server with a light `HEAD` request: every 45 s while all is well, every 5 s during a
problem, never in the background. If your server doesn't answer, it asks Google's connectivity
check, to tell "server down" from "no internet". The phone's own network events and your API calls
make it react at once.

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

**Change the look and the words.** English and Bangla are built in and follow the app's language.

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

To draw your own banner, pass `bannerBuilder: (context, kind) => ...`.

**Change the times and limits** with `config`, in place of `serverUrl`:

```dart
ConnectionBanner.init(
  config: const ConnectionConfig(
    serverUrl: 'https://api.example.com',
    connectedInterval: Duration(minutes: 2),
    showSlowBanner: false,
  ),
)
```

## Good to know

- Only the server's address is checked, not a path in it. Any answer counts as reachable, an error
  page (500) too.
- On the web the browser hides the answer's status, so a Wi-Fi sign-in page shows as "no internet".
- On desktop the status stays `connected`.

Android, iOS and React Native: https://github.com/muktadirsonyy911/connection_banner
