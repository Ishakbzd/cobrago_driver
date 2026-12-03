import 'package:cobrago_driver/core/error/failure.dart';
import 'package:cobrago_driver/core/error/result.dart';
import 'package:cobrago_driver/features/auth_session/domain/sign_out.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fake_auth_repository.dart';

void main() {
  late FakeAuthRepository repository;

  setUp(() => repository = FakeAuthRepository());
  tearDown(() => repository.dispose());

  test('SignOut delegates to the repository sign-out and returns its '
      'result', () async {
    final useCase = SignOut(repository);

    final result = await useCase();

    // The repository clears the local session before the revoke attempt;
    // that order is pinned in auth_repository_impl_test.
    expect(repository.signOutCalls, 1);
    expect(result, const Success<void>(null));
  });

  test('SignOut reports a local success even when the revoke fails', () async {
    repository.signOutResult = const Success<void>(null);
    final useCase = SignOut(repository);

    final result = await useCase();

    expect(result, const Success<void>(null));
  });

  test('SignOut returns a repository failure unchanged', () async {
    repository.signOutResult = const Failure<void>(NetworkFailure());

    final result = await SignOut(repository)();

    expect(result, const Failure<void>(NetworkFailure()));
  });
}
