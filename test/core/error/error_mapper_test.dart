import 'dart:convert';
import 'dart:io';

import 'package:cobrago_driver/core/error/error_mapper.dart';
import 'package:cobrago_driver/core/error/failure.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _fixture(String name) {
  final raw = File('test/fixtures/api/errors/$name.json').readAsStringSync();
  return jsonDecode(raw) as Map<String, dynamic>;
}

AppFailure _mapFixture(String name, int status) {
  final body = _fixture(name);
  final fieldErrors = <String, List<String>>{};
  final rawErrors = body['errors'];
  if (rawErrors is Map<String, dynamic>) {
    rawErrors.forEach((key, value) {
      fieldErrors[key] = (value as List<dynamic>).cast<String>();
    });
  }
  return const ErrorMapper().map(
    statusCode: status,
    errorCode: body['error_code'] as String?,
    fieldErrors: fieldErrors,
  );
}

void main() {
  test('VALIDATION_ERROR maps to ValidationFailure and keeps field errors', () {
    final failure = _mapFixture('validation_error', 422);

    expect(failure, isA<ValidationFailure>());
    expect(
      (failure as ValidationFailure).fieldErrors.keys,
      containsAll(['identifier', 'password']),
    );
  });

  test('UNAUTHENTICATED maps to UnauthenticatedFailure', () {
    expect(_mapFixture('unauthenticated', 401), isA<UnauthenticatedFailure>());
  });

  test('FORBIDDEN maps to ForbiddenFailure', () {
    expect(_mapFixture('forbidden', 403), isA<ForbiddenFailure>());
  });

  test('NOT_FOUND maps to NotFoundFailure', () {
    expect(_mapFixture('not_found', 404), isA<NotFoundFailure>());
  });

  test('INVALID_STATE maps to InvalidStateFailure', () {
    expect(_mapFixture('invalid_state', 409), isA<InvalidStateFailure>());
  });

  test('CONFLICT maps to ConflictFailure', () {
    expect(_mapFixture('conflict', 409), isA<ConflictFailure>());
  });

  test('IDEMPOTENCY_MISMATCH maps to IdempotencyMismatchFailure', () {
    expect(
      _mapFixture('idempotency_mismatch', 422),
      isA<IdempotencyMismatchFailure>(),
    );
  });

  test('WAIT_NOT_ELAPSED maps to ValidationFailure with its field errors', () {
    final failure = _mapFixture('wait_not_elapsed', 422);

    expect(failure, isA<ValidationFailure>());
    expect(
      (failure as ValidationFailure).fieldErrors.keys,
      contains('unreachable'),
    );
  });

  test('a 429 without a code maps to RateLimitedFailure', () {
    expect(_mapFixture('too_many_requests', 429), isA<RateLimitedFailure>());
  });

  test('a 5xx without a code maps to ServerFailure', () {
    expect(_mapFixture('server_error', 500), isA<ServerFailure>());
    expect(_mapFixture('server_error', 503), isA<ServerFailure>());
  });

  test('no response maps to NetworkFailure', () {
    expect(const ErrorMapper().map(), isA<NetworkFailure>());
  });

  test('an unknown code falls back to the failure of its HTTP status', () {
    const mapper = ErrorMapper();

    expect(
      mapper.map(statusCode: 403, errorCode: 'DRIVER_UNAVAILABLE'),
      isA<ForbiddenFailure>(),
    );
    expect(
      mapper.map(statusCode: 404, errorCode: 'WHATEVER'),
      isA<NotFoundFailure>(),
    );
    expect(
      mapper.map(statusCode: 401, errorCode: 'WHATEVER'),
      isA<UnauthenticatedFailure>(),
    );
    expect(
      mapper.map(statusCode: 422, errorCode: 'PAYMENT_DECLINED'),
      isA<ValidationFailure>(),
    );
    expect(
      mapper.map(statusCode: 429, errorCode: 'WHATEVER'),
      isA<RateLimitedFailure>(),
    );
    expect(
      mapper.map(statusCode: 500, errorCode: 'WHATEVER'),
      isA<ServerFailure>(),
    );
  });

  test('VALIDATION_ERROR without an errors object keeps an empty map', () {
    final failure = const ErrorMapper().map(
      statusCode: 422,
      errorCode: 'VALIDATION_ERROR',
    );

    expect((failure as ValidationFailure).fieldErrors, isEmpty);
  });

  test('a 409 with no code falls to UnknownFailure until O-1 is answered', () {
    // O-1 is open: ERROR_MAP names two failures for 409 and says nothing about
    // an unknown code. The mapper does not guess (see DECISIONS.md, section 6).
    expect(
      const ErrorMapper().map(statusCode: 409, errorCode: 'WHATEVER'),
      isA<UnknownFailure>(),
    );
  });
}
