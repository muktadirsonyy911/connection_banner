Add the interceptor once, where the app makes its Dio:

```dart
import 'package:connection_banner/connection_banner.dart';
import 'package:connection_banner_dio/connection_banner_dio.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

const serverUrl = 'https://api.example.com';

final dio = Dio(BaseOptions(baseUrl: serverUrl))
  ..interceptors.add(ConnectionInterceptor());

void main() => runApp(
  MaterialApp(
    builder: ConnectionBanner.init(serverUrl: serverUrl),
    home: const Scaffold(),
  ),
);
```

A whole app, with screens that load again after a reconnect:
[connection_banner's example](https://pub.dev/packages/connection_banner/example).
