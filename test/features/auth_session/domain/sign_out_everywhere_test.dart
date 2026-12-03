import 'package:cobrago_driver/core/error/failure.dart';
import 'package:cobrago_driver/core/error/result.dart';
import 'package:cobrago_driver/features/auth_session/domain/sign_out_everywhere.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fake_auth_repository.dart';

void main() {
  late FakeAuthRepository repository;

  setUp(() => repository = FakeAuthRepository());
  tearDown(() => repository.dispose());

  test('SignOutEverywhere clears the local session only after the server '
      'succeeds', () async {
    final useCase = SignOutEverywhere(repository);

    final result = await useCase();

    // Server-first (O-5): the repository clears the token only on success;
    // auth_repository_impl_test pins that order.
    expect(repository.signOutEverywhereCalls, 1);
    expect(result, const Success<void>(null));
  });

  test('SignOutEverywhere returns the failure and keeps the session when '
      'offline', () async {
    repository.signOutEverywhereResult = const Failure<void>(NetworkFailure());
    final useCase = SignOutEverywhere(repository);

    final result = await useCase();

    expect(result, const Failure<void>(NetworkFailure()));
  });
}
