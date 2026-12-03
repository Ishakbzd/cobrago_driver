import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cobrago_driver/core/config/app_config.dart';
import 'package:cobrago_driver/core/logging/app_logger.dart';
import 'package:cobrago_driver/core/network/auth_interceptor.dart';
import 'package:cobrago_driver/core/network/dio_factory.dart';
import 'package:cobrago_driver/core/network/session_signals.dart';
import 'package:cobrago_driver/core/storage/token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/capturing_log_output.dart';

class MockTokenStore extends Mock implements TokenStore {}

/// Returns a fixed status and body and remembers the request it received.
class _CapturingAdapter implements HttpClientAdapter {
  _CapturingAdapter({required this.statusCode, required this.body});

  final int statusCode;
  final Object body;
  RequestOptions? lastRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    return ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> _fixture(String path) {
  return jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
}

Dio _plainDio() {
  return Dio(BaseOptions(baseUrl: 'https://api.example.com/api/v1/driver'));
}

void main() {
  late MockTokenStore tokenStore;
  late SessionSignals signals;

  setUp(() {
    tokenStore = MockTokenStore();
    signals = SessionSignals();
  });

  tearDown(() => signals.dispose());

  test('a stored token is attached as the Authorization bearer header',
      () async {
    when(() => tokenStore.readToken()).thenAnswer((_) async => 'stored-token');
    final dio = _plainDio()
      ..interceptors.add(
        AuthInterceptor(tokenStore: tokenStore, signals: signals),
      );
    final adapter = _CapturingAdapter(
      statusCode: 200,
      body: _fixture('test/fixtures/api/envelope/success_object.json'),
    );
    dio.httpClientAdapter = adapter;

    await dio.get<Object?>('/sessions');

    expect(
      adapter.lastRequest!.headers['Authorization'],
      'Bearer stored-token',
    );
  });

  test('no Authorization header is attached to POST /auth/login', () async {
    when(() => tokenStore.readToken()).thenAnswer((_) async => 'stored-token');
    final dio = _plainDio()
      ..interceptors.add(
        AuthInterceptor(tokenStore: tokenStore, signals: signals),
      );
    final adapter = _CapturingAdapter(
      statusCode: 200,
      body: _fixture('test/fixtures/api/auth/login_success.json'),
    );
    dio.httpClientAdapter = adapter;

    await dio.post<Object?>('/auth/login', data: {'identifier': 'a'});

    expect(adapter.lastRequest!.headers.containsKey('Authorization'), isFalse);
    verifyNever(() => tokenStore.readToken());
  });

  test('an explicit Authorization header is not overwritten', () async {
    when(() => tokenStore.readToken()).thenAnswer((_) async => 'stored-token');
    final dio = _plainDio()
      ..interceptors.add(
        AuthInterceptor(tokenStore: tokenStore, signals: signals),
      );
    final adapter = _CapturingAdapter(
      statusCode: 200,
      body: _fixture('test/fixtures/api/envelope/success_null_data.json'),
    );
    dio.httpClientAdapter = adapter;

    await dio.delete<Object?>(
      '/auth/sessions/current',
      options: Options(headers: {'Authorization': 'Bearer explicit-token'}),
    );

    expect(
      adapter.lastRequest!.headers['Authorization'],
      'Bearer explicit-token',
    );
  });

  test('a 401 on a protected route emits the session-expired signal',
      () async {
    when(() => tokenStore.readToken()).thenAnswer((_) async => null);
    final emitted = <SessionSignal>[];
    final subscription = signals.signals.listen(emitted.add);
    final dio = _plainDio()
      ..interceptors.add(
        AuthInterceptor(tokenStore: tokenStore, signals: signals),
      )
      ..httpClientAdapter = _CapturingAdapter(
        statusCode: 401,
        body: _fixture('test/fixtures/api/errors/unauthenticated.json'),
      );

    await expectLater(
      dio.get<Object?>('/sessions'),
      throwsA(isA<DioException>()),
    );
    await Future<void>.delayed(Duration.zero);

    expect(emitted, [SessionSignal.expired]);
    await subscription.cancel();
  });

  test('a 401 on POST /auth/login emits nothing', () async {
    when(() => tokenStore.readToken()).thenAnswer((_) async => null);
    final emitted = <SessionSignal>[];
    final subscription = signals.signals.listen(emitted.add);
    final dio = _plainDio()
      ..interceptors.add(
        AuthInterceptor(tokenStore: tokenStore, signals: signals),
      )
      ..httpClientAdapter = _CapturingAdapter(
        statusCode: 401,
        body: _fixture('test/fixtures/api/errors/unauthenticated.json'),
      );

    await expectLater(
      dio.post<Object?>('/auth/login', data: {}),
      throwsA(isA<DioException>()),
    );
    await Future<void>.delayed(Duration.zero);

    expect(emitted, isEmpty);
    await subscription.cancel();
  });

  test('a 403 emits the deactivated signal', () async {
    when(() => tokenStore.readToken()).thenAnswer((_) async => null);
    final emitted = <SessionSignal>[];
    final subscription = signals.signals.listen(emitted.add);
    final dio = _plainDio()
      ..interceptors.add(
        AuthInterceptor(tokenStore: tokenStore, signals: signals),
      )
      ..httpClientAdapter = _CapturingAdapter(
        statusCode: 403,
        body: _fixture('test/fixtures/api/errors/forbidden.json'),
      );

    await expectLater(
      dio.get<Object?>('/profile'),
      throwsA(isA<DioException>()),
    );
    await Future<void>.delayed(Duration.zero);

    expect(emitted, [SessionSignal.deactivated]);
    await subscription.cancel();
  });

  test('the token never appears in the log output on a full roundtrip',
      () async {
    const token = '1|auth-fixture-token-value';
    when(() => tokenStore.readToken()).thenAnswer((_) async => token);
    final output = CapturingLogOutput();
    final dio = const DioFactory().create(
      config: AppConfig.fromMap({
        'APP_ENV': 'dev',
        'API_BASE_URL': 'https://api.example.com',
      }),
      authInterceptor: AuthInterceptor(
        tokenStore: tokenStore,
        signals: signals,
      ),
      logger: AppLogger(name: 'http', level: AppLogLevel.debug, output: output),
    )..httpClientAdapter = _CapturingAdapter(
      statusCode: 200,
      body: _fixture('test/fixtures/api/envelope/success_object.json'),
    );

    await dio.get<Object?>('/sessions');

    expect(output.lines, isNotEmpty);
    expect(output.lines.where((line) => line.contains(token)), isEmpty);
  });
}
