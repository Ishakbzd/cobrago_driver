import 'dart:convert';
import 'dart:io';

import 'package:cobrago_driver/core/config/app_config.dart';
import 'package:cobrago_driver/core/logging/app_logger.dart';
import 'package:cobrago_driver/core/network/dio_factory.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

import '../../helpers/capturing_log_output.dart';

AppConfig _config() => AppConfig.fromMap({
  'APP_ENV': 'dev',
  'API_BASE_URL': 'https://api.example.com',
});

Object? _fixture(String name) {
  final raw = File('test/fixtures/api/envelope/$name.json').readAsStringSync();
  return jsonDecode(raw);
}

void main() {
  test('the request logger records method, path and status only', () async {
    final output = CapturingLogOutput();
    final dio = const DioFactory().create(
      config: _config(),
      logger: AppLogger(name: 'http', output: output),
    );
    DioAdapter(dio: dio).onGet(
      '/profile',
      (server) => server.reply(200, _fixture('success_object')),
    );

    await dio.get<Object?>(
      '/profile',
      queryParameters: {'note': '+16135550123'},
      options: Options(headers: {'Authorization': 'Bearer secret-token'}),
    );

    final lines = output.lines.join('\n');
    expect(lines, contains('GET'));
    expect(lines, contains('/profile'));
    expect(lines, contains('200'));
  });

  test('no header, body or query value reaches the output', () async {
    final output = CapturingLogOutput();
    final dio = const DioFactory().create(
      config: _config(),
      logger: AppLogger(name: 'http', output: output),
    );
    DioAdapter(dio: dio).onPost(
      '/probe',
      (server) => server.reply(200, {'success': true, 'data': null}),
      data: {'password': 'hunter2', 'note': 'body-value'},
    );

    await dio.post<Object?>(
      '/probe',
      data: {'password': 'hunter2', 'note': 'body-value'},
      queryParameters: {'note': '+16135550123'},
      options: Options(headers: {'Authorization': 'Bearer secret-token'}),
    );

    final lines = output.lines.join('\n');
    expect(lines, isNot(contains('hunter2')));
    expect(lines, isNot(contains('body-value')));
    expect(lines, isNot(contains('secret-token')));
    expect(lines, isNot(contains('+16135550123')));
    expect(lines, isNot(contains('note=')));
  });
}
