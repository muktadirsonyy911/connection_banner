# connection_banner_dio

Tells [connection_banner](https://pub.dev/packages/connection_banner) what each Dio call saw, so the
banner reacts at once instead of at its next check.

```bash
flutter pub add connection_banner connection_banner_dio
```

```dart
import 'package:connection_banner_dio/connection_banner_dio.dart';

dio.interceptors.add(ConnectionInterceptor());
```

The app also needs the banner itself, one line in `MaterialApp`: see
[connection_banner](https://pub.dev/packages/connection_banner).

Add it only to a Dio that calls your own server: another site being down says nothing about yours.

It only watches: it never changes a call or sends one again. For payments, see
[Payments and other writes](https://pub.dev/packages/connection_banner#payments-and-other-writes).

## Author

Created and maintained by [Muktadir Sony](https://muktadirsony.vercel.app).
