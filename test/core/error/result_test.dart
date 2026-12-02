import 'package:cobrago_driver/core/error/failure.dart';
import 'package:cobrago_driver/core/error/result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Success carries its value', () {
    const result = Success<int>(42);

    expect(result.value, 42);
  });

  test('Failure carries the domain failure and exposes no value', () {
    const Result<int> result = Failure<int>(NetworkFailure());

    final rendered = switch (result) {
      Success(:final value) => 'value:$value',
      Failure(:final failure) => 'failure:${failure.runtimeType}',
    };

    expect(rendered, 'failure:NetworkFailure');
  });

  test('Result cases compare by value', () {
    expect(const Success<int>(1), const Success<int>(1));
    expect(const Success<int>(1), isNot(const Success<int>(2)));
    expect(
      const Failure<int>(ValidationFailure()),
      const Failure<int>(ValidationFailure()),
    );
    expect(
      const Failure<int>(NetworkFailure()),
      isNot(const Failure<int>(ServerFailure())),
    );
  });
}
