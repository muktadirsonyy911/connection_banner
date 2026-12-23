/// Dio interceptor for `connection_banner`.
library;

import 'package:connection_banner/connection_banner.dart';
import 'package:dio/dio.dart';

/// Tells the monitor what each API call saw: an answer (and how long it
/// took), or no answer at all. Never changes the call itself.
///
/// ```dart
/// dio.interceptors.add(ConnectionInterceptor());
/// ```
///
/// Add it only to a Dio that calls the app's own server: another site being
/// down says nothing about yours.
class ConnectionInterceptor extends Interceptor {
  static const String _key = '_connection_banner_watch';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra[_key] = Stopwatch()..start();
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    _answered(response.requestOptions);
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.response != null) {
      // An error page is still an answer: the server is reachable.
      _answered(err.requestOptions);
    } else if (isNetworkFailure(err)) {
      ConnectionMonitor.instance.reportNetworkFailure();
    }
    handler.next(err);
  }

  static void _answered(RequestOptions options) {
    final Object? watch = options.extra.remove(_key);
    if (watch is Stopwatch) {
      ConnectionMonitor.instance.reportServerAnswered(watch.elapsed);
    }
  }

  /// Whether [err] means the request got no answer because of the network
  /// (not a cancel, not a bad answer).
  static bool isNetworkFailure(DioException err) => switch (err.type) {
    DioExceptionType.connectionError ||
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout ||
    DioExceptionType.badCertificate => true,
    DioExceptionType.unknown => _looksLikeNetwork(err.error),
    _ => false,
  };

  // By name: dart:io's exceptions don't exist on web.
  static bool _looksLikeNetwork(Object? error) {
    final String text = '$error'.toLowerCase();
    return const [
      'socketexception',
      'handshakeexception',
      'tlsexception',
      'httpexception',
      'connection closed',
      'connection reset',
      'failed host lookup',
      'network is unreachable',
    ].any(text.contains);
  }
}
