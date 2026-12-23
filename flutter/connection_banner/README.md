# connection_banner

Tells the user what is wrong with the connection, and loads failed screens again when it is back.
Android, iOS and web.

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

## Use

```dart
MaterialApp(
  builder: ConnectionBanner.init(serverUrl: 'https://api.example.com'),
)
```

If the app has a `builder` already, pass it: `ConnectionBanner.init(..., builder: yours)`.

```dart
dio.interceptors.add(ConnectionInterceptor()); // package connection_banner_dio
final client = WatchedHttpClient();            // package http

RetryOnReconnect(onRetry: reload, child: ErrorView());
```

`ConnectionMonitor.instance` is a `ValueListenable<ConnectionInfo>`. On the web the browser hides
the answer's status, so a Wi-Fi sign-in page shows as "no internet". On desktop the status stays
`connected`.

**Give the interceptors only to clients that call your own server.** Another site being down says
nothing about yours.

Full guide: https://github.com/muktadirsonyy911/connection_banner
