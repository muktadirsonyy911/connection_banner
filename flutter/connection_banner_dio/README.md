# connection_banner_dio

Tells [connection_banner](https://pub.dev/packages/connection_banner) what each Dio call saw, so the
banner reacts at once instead of at its next check.

```dart
dio.interceptors.add(ConnectionInterceptor());
```

Add it only to a Dio that calls your own server: another site being down says nothing about yours.
