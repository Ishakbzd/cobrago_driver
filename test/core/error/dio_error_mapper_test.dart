import 'dart:convert';
import 'dart:io';

import 'package:cobrago_driver/core/config/app_config.dart';
import 'package:cobrago_driver/core/error/failure.dart';
import 'package:cobrago_driver/core/network/dio_error_mapper.dart';
import 'package:cobrago_driver/core/network/dio_factory.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

AppConfig _config() => AppConfig.fromMap({
  'APP_ENV': 'dev',
  'API_BASE_URL': 'https://api.example.com',
});

void main() {
  test('a timeout maps to NetworkFailure', () {
    final failure = const DioErrorMapper().map(
      DioException(
        requestOptions: RequestOptions(path: '/profile'),
        type: DioExceptionType.connectionTimeout,
      ),
    );

    expect(failure, isA<NetworkFailure>());
  });

  test(
    'a 409 INVALID_STATE through the factory maps to InvalidStateFailure',
    () async {
      final dio = const DioFactory().create(config: _config());
      DioAdapter(dio: dio).onGet(
        '/profile',
        (server) => server.reply(
          409,
          jsonDecode(
            File(
              'test/fixtures/api/errors/invalid_state.json',
            ).readAsStringSync(),
          ),
        ),
      );

      try {
        await dio.get<Object?>('/profile');
        fail('expected a DioException');
      } on DioException catch (error) {
        expect(const DioErrorMapper().map(error), isA<InvalidStateFailure>());
      }
    },
  );
}
