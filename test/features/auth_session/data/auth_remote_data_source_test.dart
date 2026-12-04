import 'dart:convert';
import 'dart:io';

import 'package:cobrago_driver/core/config/app_config.dart';
import 'package:cobrago_driver/core/network/auth_interceptor.dart';
import 'package:cobrago_driver/core/network/dio_factory.dart';
import 'package:cobrago_driver/core/network/idempotency_interceptor.dart';
import 'package:cobrago_driver/core/network/session_signals.dart';
import 'package:cobrago_driver/core/storage/token_store.dart';
import 'package:cobrago_driver/features/auth_session/data/auth_remote_data_source.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/capturing_http_adapter.dart';

class MockTokenStore extends Mock implements TokenStore {}

Object _fixture(String path) {
  return jsonDecode(File(path).readAsStringSync()) as Object;
}

Dio _dio() {
  return const DioFactory().create(
    config: AppConfig.fromMap({
      'APP_ENV': 'dev',
      'API_BASE_URL': 'https://api.example.com',
    }),
    idempotencyInterceptor: const IdempotencyInterceptor(),
  );
}

void main() {
  test('sign-in posts identifier and password to /auth/login and nothing '
      'else', () async {
    final dio = _dio();
    DioAdapter(dio: dio).onPost(
      '/auth/login',
      (server) => server.reply(
        200,
        _fixture('test/fixtures/api/auth/login_success.json'),
      ),
      data: {
        'identifier': 'driver@example.com',
        'password': 's3cret-pass',
      },
    );

    final model = await AuthRemoteDataSource(dio).signIn(
      identifier: 'driver@example.com',
      password: 's3cret-pass',
    );

    expect(model.token, '1|auth-fixture-token-value');
  });

  test('the stored token is attached as the bearer header on '
      'GET /auth/sessions', () async {
    final tokenStore = MockTokenStore();
    when(tokenStore.readToken).thenAnswer((_) async => 'stored-token');
    final signals = SessionSignals();
    addTearDown(signals.dispose);
    final adapter = CapturingHttpAdapter(
      statusCode: 200,
      body: _fixture('test/fixtures/api/auth/sessions.json'),
    );
    final dio = const DioFactory().create(
      config: AppConfig.fromMap({
        'APP_ENV': 'dev',
        'API_BASE_URL': 'https://api.example.com',
      }),
      authInterceptor: AuthInterceptor(
        tokenStore: tokenStore,
        signals: signals,
      ),
    )..httpClientAdapter = adapter;

    final sessions = await AuthRemoteDataSource(dio).listSessions();

    expect(
      adapter.lastRequest!.headers['Authorization'],
      'Bearer stored-token',
    );
    expect(sessions, hasLength(2));
    expect(sessions.first.toEntity().id, 'session-1');
  });

  test('sign-out sends DELETE to /auth/sessions/current with the explicit '
      'token', () async {
    final adapter = CapturingHttpAdapter(
      statusCode: 200,
      body: _fixture('test/fixtures/api/envelope/success_null_data.json'),
    );
    final source = AuthRemoteDataSource(_dio()..httpClientAdapter = adapter);

    await source.signOut(
      token: 'revoked-token',
      idempotencyKey: 'sign-out-key',
    );

    expect(adapter.lastRequest!.method, 'DELETE');
    expect(adapter.lastRequest!.uri.path, endsWith('/auth/sessions/current'));
    expect(
      adapter.lastRequest!.headers['Authorization'],
      'Bearer revoked-token',
    );
    expect(adapter.lastRequest!.headers['Idempotency-Key'], 'sign-out-key');
  });

  test('sign-out-everywhere sends DELETE to /auth/sessions with the explicit '
      'token', () async {
    final adapter = CapturingHttpAdapter(
      statusCode: 200,
      body: _fixture('test/fixtures/api/envelope/success_null_data.json'),
    );
    final source = AuthRemoteDataSource(_dio()..httpClientAdapter = adapter);

    await source.signOutEverywhere(
      token: 'revoked-token',
      idempotencyKey: 'sign-out-everywhere-key',
    );

    expect(adapter.lastRequest!.method, 'DELETE');
    expect(adapter.lastRequest!.uri.path, endsWith('/auth/sessions'));
    expect(
      adapter.lastRequest!.headers['Authorization'],
      'Bearer revoked-token',
    );
    expect(
      adapter.lastRequest!.headers['Idempotency-Key'],
      'sign-out-everywhere-key',
    );
  });

  test('the two sign-out calls carry a distinct key each, and sign-in and the '
      'session list carry none', () async {
    final loginAdapter = CapturingHttpAdapter(
      statusCode: 200,
      body: _fixture('test/fixtures/api/auth/login_success.json'),
    );
    await AuthRemoteDataSource(
      _dio()..httpClientAdapter = loginAdapter,
    ).signIn(identifier: 'driver@example.com', password: 'pw');
    expect(
      loginAdapter.lastRequest!.headers.containsKey('Idempotency-Key'),
      isFalse,
    );

    final sessionsAdapter = CapturingHttpAdapter(
      statusCode: 200,
      body: _fixture('test/fixtures/api/auth/sessions.json'),
    );
    await AuthRemoteDataSource(
      _dio()..httpClientAdapter = sessionsAdapter,
    ).listSessions();
    expect(
      sessionsAdapter.lastRequest!.headers.containsKey('Idempotency-Key'),
      isFalse,
    );

    final signOutAdapter = CapturingHttpAdapter(
      statusCode: 200,
      body: _fixture('test/fixtures/api/envelope/success_null_data.json'),
    );
    await AuthRemoteDataSource(
      _dio()..httpClientAdapter = signOutAdapter,
    ).signOut(token: 't', idempotencyKey: 'sign-out-key');
    expect(
      signOutAdapter.lastRequest!.headers['Idempotency-Key'],
      'sign-out-key',
    );

    final everywhereAdapter = CapturingHttpAdapter(
      statusCode: 200,
      body: _fixture('test/fixtures/api/envelope/success_null_data.json'),
    );
    await AuthRemoteDataSource(
      _dio()..httpClientAdapter = everywhereAdapter,
    ).signOutEverywhere(token: 't', idempotencyKey: 'everywhere-key');
    expect(
      everywhereAdapter.lastRequest!.headers['Idempotency-Key'],
      'everywhere-key',
    );
  });
}
