import 'package:cobrago_driver/core/error/failure.dart';
import 'package:cobrago_driver/core/error/result.dart';
import 'package:cobrago_driver/features/auth_session/domain/sign_in.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fake_auth_repository.dart';

void main() {
  late FakeAuthRepository repository;

  setUp(() => repository = FakeAuthRepository());
  tearDown(() => repository.dispose());

  test('SignIn passes the identifier and password to the repository '
      'unchanged', () async {
    final useCase = SignIn(repository);

    await useCase(identifier: 'driver@example.com', password: 's3cret-pass');

    expect(repository.signInCalls, 1);
    expect(repository.lastIdentifier, 'driver@example.com');
    expect(repository.lastPassword, 's3cret-pass');
  });

  test('SignIn returns the repository failure unchanged', () async {
    repository.signInResult = const Failure<void>(UnauthenticatedFailure());
    final useCase = SignIn(repository);

    final result = await useCase(
      identifier: 'driver@example.com',
      password: 'wrong',
    );

    expect(result, const Failure<void>(UnauthenticatedFailure()));
  });

  test('SignIn returns the repository success unchanged', () async {
    final useCase = SignIn(repository);

    final result = await useCase(
      identifier: 'driver@example.com',
      password: 's3cret-pass',
    );

    expect(result, const Success<void>(null));
  });
}
