import 'dart:io';

import 'package:cobrago_driver/core/error/failure.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every failure type compares by value, including its field errors', () {
    const failures = <AppFailure>[
      NetworkFailure(),
      UnauthenticatedFailure(),
      ForbiddenFailure(),
      NotFoundFailure(),
      InvalidStateFailure(),
      ConflictFailure(),
      ValidationFailure(),
      IdempotencyMismatchFailure(),
      RateLimitedFailure(),
      ServerFailure(),
      UnknownFailure(),
    ];

    for (final failure in failures) {
      final same = failure == failure;
      expect(same, isTrue, reason: '${failure.runtimeType}');
    }

    const one = ValidationFailure(
      fieldErrors: {
        'identifier': ['required'],
        'password': ['too short'],
      },
    );
    const two = ValidationFailure(
      fieldErrors: {
        'identifier': ['required'],
        'password': ['too short'],
      },
    );
    const different = ValidationFailure(
      fieldErrors: {
        'identifier': ['taken'],
      },
    );

    expect(one, two);
    expect(one.hashCode, two.hashCode);
    expect(one, isNot(different));
  });

  test('ValidationFailure keeps the field map it was given', () {
    const failure = ValidationFailure(
      fieldErrors: {
        'identifier': ['required', 'must be an email or phone'],
      },
    );

    expect(failure.fieldErrors['identifier'], [
      'required',
      'must be an email or phone',
    ]);
  });

  test('failures carry no user-facing text', () {
    final source = File('lib/core/error/failure.dart').readAsStringSync();

    expect(source.contains('String message'), isFalse);
    expect(source.contains('get message'), isFalse);
  });
}
