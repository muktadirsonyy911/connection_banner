import 'package:http/http.dart' as http;

import 'monitor.dart';

/// An `http` client that tells the monitor what each call saw. Never changes
/// the call. Use it for calls to the app's own server only: another site
/// being down says nothing about yours.
class WatchedHttpClient extends http.BaseClient {
  WatchedHttpClient([http.Client? inner]) : _inner = inner ?? http.Client();

  final http.Client _inner;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final Stopwatch watch = Stopwatch()..start();
    try {
      final http.StreamedResponse response = await _inner.send(request);
      if (const {502, 503, 504}.contains(response.statusCode)) {
        // A gateway whose server is down.
        ConnectionMonitor.instance.reportNetworkFailure();
      } else {
        ConnectionMonitor.instance.reportServerAnswered(watch.elapsed);
      }
      return response;
    } on http.RequestAbortedException {
      rethrow; // The app cancelled it.
    } on Exception {
      ConnectionMonitor.instance.reportNetworkFailure();
      rethrow;
    }
  }

  @override
  void close() => _inner.close();
}
