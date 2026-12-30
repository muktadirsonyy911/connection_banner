import 'package:connection_banner_dio/connection_banner_dio.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers with [status], or fails like a dead network when null.
class _Adapter implements HttpClientAdapter {
  _Adapter(this.status);

  final int? status;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final int? code = status;
    if (code != null) return ResponseBody.fromString('', code);
    throw DioException.connectionError(requestOptions: options, reason: 'x');
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final List<String> calls = [];
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('connection_banner'), (
        call,
      ) async {
        calls.add(call.method);
        return null;
      });
  setUp(calls.clear);

  Dio dio(int? status) => Dio(BaseOptions(baseUrl: 'https://a.com'))
    ..httpClientAdapter = _Adapter(status)
    ..interceptors.add(ConnectionInterceptor());

  test('an answer, even an error page, is reported as one', () async {
    await dio(200).get<void>('/');
    await expectLater(dio(500).get<void>('/'), throwsA(isA<DioException>()));
    expect(calls, ['reportServerAnswered', 'reportServerAnswered']);
  });

  test('a gateway without its server is a failure', () async {
    await expectLater(dio(503).get<void>('/'), throwsA(isA<DioException>()));
    expect(calls, ['reportNetworkFailure']);
  });

  test('no answer is a network failure', () async {
    await expectLater(dio(null).get<void>('/'), throwsA(isA<DioException>()));
    expect(calls, ['reportNetworkFailure']);
  });

  test('a cancel is not a network failure', () {
    final RequestOptions options = RequestOptions();
    expect(
      ConnectionInterceptor.isNetworkFailure(
        DioException.requestCancelled(requestOptions: options, reason: null),
      ),
      isFalse,
    );
  });
}
