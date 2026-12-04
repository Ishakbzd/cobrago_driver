import 'package:cobrago_driver/core/network/idempotency_interceptor.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/capturing_http_adapter.dart';

Dio _plainDio() {
  return Dio(BaseOptions(baseUrl: 'https://api.example.com/api/v1/driver'))
    ..interceptors.add(const IdempotencyInterceptor());
}

Options _withKey(String key) {
  return Options(extra: {IdempotencyInterceptor.extraKey: key});
}

Dio _dioWithAdapter() {
  return _plainDio()
    ..httpClientAdapter = CapturingHttpAdapter(
      statusCode: 200,
      body: {'ok': true},
    );
}

void main() {
  test('a mutating call sends the key the caller supplies', () async {
    final dio = _dioWithAdapter();
    final adapter = dio.httpClientAdapter as CapturingHttpAdapter;

    await dio.post<Object?>('/rides/1/advance', options: _withKey('key-1'));

    expect(adapter.lastRequest!.headers['Idempotency-Key'], 'key-1');
  });

  test('a retried call sends the same key again', () async {
    final dio = _dioWithAdapter();
    final adapter = dio.httpClientAdapter as CapturingHttpAdapter;

    await dio.patch<Object?>('/rides/1/advance', options: _withKey('key-1'));
    await dio.patch<Object?>('/rides/1/advance', options: _withKey('key-1'));

    expect(adapter.lastRequest!.headers['Idempotency-Key'], 'key-1');
  });

  test('no key is invented, and a GET never carries one', () async {
    final dio = _dioWithAdapter();
    final adapter = dio.httpClientAdapter as CapturingHttpAdapter;

    await dio.post<Object?>('/rides/1/advance');
    expect(
      adapter.lastRequest!.headers.containsKey('Idempotency-Key'),
      isFalse,
    );

    await dio.get<Object?>('/rides/1', options: _withKey('key-1'));
    expect(
      adapter.lastRequest!.headers.containsKey('Idempotency-Key'),
      isFalse,
    );
  });

  test('an explicit header is left untouched', () async {
    final dio = _dioWithAdapter();
    final adapter = dio.httpClientAdapter as CapturingHttpAdapter;

    await dio.delete<Object?>(
      '/rides/1',
      options: Options(
        extra: {IdempotencyInterceptor.extraKey: 'from-extra'},
        headers: {'Idempotency-Key': 'explicit'},
      ),
    );

    expect(adapter.lastRequest!.headers['Idempotency-Key'], 'explicit');
  });
}
