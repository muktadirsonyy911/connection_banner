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
banner. It works with `MaterialApp.router`, `CupertinoApp` and `WidgetsApp` too. If the app has a
`builder` already, pass it: `ConnectionBanner.init(..., builder: yours)`.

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

**Load a failed screen again after a reconnect.** Wrap its error view:

```dart
RetryOnReconnect(onRetry: reload, child: ErrorView())
```

**React at once when an API call fails**, instead of at the next check:

```dart
final client = WatchedHttpClient();            // package http
dio.interceptors.add(ConnectionInterceptor()); // Dio: package connection_banner_dio
```

Use these only for calls to your own server. Another site being down says nothing about yours.

**Read the status:**

```dart
ValueListenableBuilder<ConnectionInfo>(
  valueListenable: ConnectionMonitor.instance,
  builder: (context, info, _) => Text(info.status.name),
)
```

**Change the look and the words.** English and Bangla are built in and follow the app's language.

```dart
ConnectionBanner.init(
  serverUrl: 'https://api.example.com',
  style: const BannerStyle(
    textStyle: TextStyle(fontFamily: 'Inter'),
    colors: {BannerKind.offline: Color(0xFF111827)},
    texts: {
      BannerKind.offline: (title: 'You are offline', message: 'Check your connection.'),
    },
  ),
)
```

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
