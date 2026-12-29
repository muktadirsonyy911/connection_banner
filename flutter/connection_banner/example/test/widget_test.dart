import 'dart:typed_data';

import 'package:connection_banner/connection_banner.dart';
import 'package:connection_banner_example/main.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeServer implements HttpClientAdapter {
  bool reachable = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (!reachable) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    return ResponseBody.fromString(
      '{"title": "hello"}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  testWidgets('a failed screen loads again after a reconnect', (tester) async {
    final server = _FakeServer();
    dio.httpClientAdapter = server;
    await tester.pumpWidget(const ExampleApp());
    ConnectionMonitor.instance.debugSet(
      const ConnectionInfo(
        status: ConnectionStatus.disconnected,
        banner: BannerKind.offline,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No internet connection'), findsOneWidget);
    expect(find.text('You are offline'), findsOneWidget);

    server.reachable = true;
    ConnectionMonitor.instance.debugSet(
      const ConnectionInfo(reconnectCount: 1),
    );
    await tester.pumpAndSettle();
    expect(find.text('No internet connection'), findsNothing);
    expect(find.text('Loaded: hello'), findsOneWidget);
  });
}
