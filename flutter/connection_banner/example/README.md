# connection_banner example

```bash
flutter run
```

Turn on airplane mode to see the banner, then tap the refresh button: the call fails. Turn airplane
mode off: the banner says "Back online" and the screen loads again by itself.

The banner needs one line, in `ExampleApp` in [lib/main.dart](lib/main.dart). The rest shows the
optional parts: the status, an `http` client the banner learns from, and `RetryOnReconnect`.
