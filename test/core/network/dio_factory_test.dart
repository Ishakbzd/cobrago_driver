import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cobrago_driver/core/config/app_config.dart';
import 'package:cobrago_driver/core/logging/app_logger.dart';
import 'package:cobrago_driver/core/network/api_exception.dart';
import 'package:cobrago_driver/core/network/dio_factory.dart';
import 'package:cobrago_driver/core/network/envelope_interceptor.dart';
import 'package:cobrago_driver/core/network/logging_interceptor.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

import '../../helpers/capturing_log_output.dart';

AppConfig _config() => AppConfig.fromMap({
  'APP_ENV': 'dev',
  'API_BASE_URL': 'https://api.example.com',
});

Object? _json(String path) {
  return jsonDecode(File(path).readAsStringSync());
}

/// An adapter that always fails as if the tablet had no signal.
class _NoResponseAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    throw DioException.connectionError(
      requestOptions: options,
      reason: 'offline',
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('the base URL is the HTTPS origin plus /api/v1/driver', () {
    final dio = const DioFactory().create(config: _config());

    expect(dio.options.baseUrl, 'https://api.example.com/api/v1/driver');
  });

  test('the connect, receive and send timeouts are the documented values', () {
    final dio = const DioFactory().create(config: _config());

    expect(dio.options.connectTimeout, const Duration(seconds: 10));
    expect(dio.options.receiveTimeout, const Duration(seconds: 20));
    expect(dio.options.sendTimeout, const Duration(seconds: 20));
  });

  test('the chain is auth, idempotency, envelope, logging, in that order', () {
    // ignore: prefer_const_constructors, Interceptor has no const ctor in Dio.
    final auth = Interceptor();
    // ignore: prefer_const_constructors, Interceptor has no const ctor in Dio.
    final idempotency = Interceptor();
    final dio = const DioFactory().create(
      config: _config(),
      authInterceptor: auth,
      idempotencyInterceptor: idempotency,
      logger: AppLogger(name: 'http', output: CapturingLogOutput()),
    );

    final chain = dio.interceptors;
    expect(chain.indexOf(auth), lessThan(chain.indexOf(idempotency)));
    expect(
      chain.indexOf(idempotency),
      lessThan(chain.indexWhere((i) => i is EnvelopeInterceptor)),
    );
    expect(
      chain.indexWhere((i) => i is EnvelopeInterceptor),
      lessThan(chain.indexWhere((i) => i is LoggingInterceptor)),
    );
  });

  test('a success envelope is unwrapped before the caller sees it', () async {
    final dio = const DioFactory().create(config: _config());
    DioAdapter(dio: dio).onGet(
      '/profile',
      (server) => server.reply(
        200,
        _json('test/fixtures/api/envelope/collection_meta.json'),
      ),
    );

    final response = await dio.get<Object?>('/profile');

    expect(response.data, [
      {'id': 1},
    ]);
    expect(response.extra['meta'], isNotNull);
  });

  test(
    'an error envelope surfaces an ApiException with code and fields',
    () async {
      final dio = const DioFactory().create(config: _config());
      DioAdapter(dio: dio).onGet(
        '/profile',
        (server) => server.reply(
          422,
          _json('test/fixtures/api/errors/validation_error.json'),
        ),
      );

      await expectLater(
        dio.get<Object?>('/profile'),
        throwsA(
          isA<DioException>().having(
            (error) => error.error,
            'error',
            isA<ApiException>()
                .having((e) => e.errorCode, 'errorCode', 'VALIDATION_ERROR')
                .having((e) => e.statusCode, 'statusCode', 422),
          ),
        ),
      );
    },
  );

  test(
    'a transport failure with no response surfaces a status-less error',
    () async {
      final dio = const DioFactory().create(config: _config())
        ..httpClientAdapter = _NoResponseAdapter();

      await expectLater(
        dio.get<Object?>('/profile'),
        throwsA(
          isA<DioException>().having(
            (error) => error.error,
            'error',
            isA<ApiException>().having((e) => e.statusCode, 'status', isNull),
          ),
        ),
      );
    },
  );
}
