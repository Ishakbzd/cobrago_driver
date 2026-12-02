import 'dart:convert';
import 'dart:io';

import 'package:cobrago_driver/core/network/api_exception.dart';
import 'package:cobrago_driver/core/network/envelope.dart';
import 'package:flutter_test/flutter_test.dart';

Object? _fixture(String name) {
  final raw = File('test/fixtures/api/envelope/$name.json').readAsStringSync();
  return jsonDecode(raw);
}

Object? _errorFixture(String name) {
  final raw = File('test/fixtures/api/errors/$name.json').readAsStringSync();
  return jsonDecode(raw);
}

void main() {
  test('a success envelope returns its data', () {
    final envelope = Envelope.fromResponse(
      statusCode: 200,
      body: _fixture('success_object'),
    );

    expect(envelope.data, {'id': 'abc', 'value': 1});
  });

  test('a success envelope with null data returns null', () {
    final envelope = Envelope.fromResponse(
      statusCode: 200,
      body: _fixture('success_null_data'),
    );

    expect(envelope.data, isNull);
  });

  test('a collection envelope keeps its meta', () {
    final envelope = Envelope.fromResponse(
      statusCode: 200,
      body: _fixture('collection_meta'),
    );

    expect(envelope.meta, isNotNull);
    expect(envelope.meta!['total'], 1);
  });

  test('an error envelope becomes an ApiException with code and errors', () {
    expect(
      () => Envelope.fromResponse(
        statusCode: 422,
        body: _errorFixture('validation_error'),
      ),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 422)
            .having((e) => e.errorCode, 'errorCode', 'VALIDATION_ERROR')
            .having((e) => e.fieldErrors.keys, 'fields', [
              'identifier',
              'password',
            ]),
      ),
    );
  });

  test('an error envelope without an error_code keeps a null code', () {
    expect(
      () => Envelope.fromResponse(
        statusCode: 429,
        body: _errorFixture('too_many_requests'),
      ),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 429)
            .having((e) => e.errorCode, 'errorCode', isNull),
      ),
    );
  });

  test('a body that is not an object becomes an ApiException with no code', () {
    expect(
      () => Envelope.fromResponse(
        statusCode: 500,
        body: _fixture('not_an_object'),
      ),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 500)
            .having((e) => e.errorCode, 'errorCode', isNull),
      ),
    );
  });

  test('unknown envelope fields are ignored', () {
    final envelope = Envelope.fromResponse(
      statusCode: 200,
      body: {
        'success': true,
        'message': 'OK',
        'data': <String, dynamic>{},
        'trace_id': 'abc',
      },
    );

    expect(envelope.data, isEmpty);
  });
}
