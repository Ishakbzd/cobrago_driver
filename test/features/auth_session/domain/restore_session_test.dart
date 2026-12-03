import 'package:cobrago_driver/features/auth_session/domain/auth_state.dart';
import 'package:cobrago_driver/features/auth_session/domain/restore_session.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fake_auth_repository.dart';

void main() {
  late FakeAuthRepository repository;

  setUp(() => repository = FakeAuthRepository());
  tearDown(() => repository.dispose());

  test(
    'RestoreSession reports signed in when the repository holds a token',
    () async {
      repository.restoreResult = const SignedInActivated();

      final state = await RestoreSession(repository)();

      expect(repository.restoreCalls, 1);
      expect(state, const SignedInActivated());
    },
  );

  test('RestoreSession reports signed out when it holds none', () async {
    final state = await RestoreSession(repository)();

    expect(state, const SignedOut());
  });
}
