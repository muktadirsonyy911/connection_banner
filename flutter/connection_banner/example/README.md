# connection_banner example

```bash
flutter run
```

Turn on airplane mode to see the banner, then tap the refresh button: the call fails. Turn airplane
mode off: the banner says "Back online" and the screen loads again by itself.

[lib/main.dart](lib/main.dart) has four numbered steps. Only the first is needed:

1. The banner: one line in `MaterialApp`.
2. The Dio interceptor, so the banner reacts at once.
3. One error view with `RetryOnReconnect`, so every failed screen loads again by itself.
4. The status, to say why it failed.
