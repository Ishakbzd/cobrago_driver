import 'package:cobrago_driver/features/auth_session/domain/auth_state.dart';
import 'package:cobrago_driver/features/auth_session/domain/observe_auth_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fake_auth_repository.dart';

void main() {
  late FakeAuthRepository repository;

  setUp(() => repository = FakeAuthRepository());
  tearDown(() => repository.dispose());

  test(
    'ObserveAuthState forwards an expiry signal as session expired',
    () async {
      final states = ObserveAuthState(repository)().asBroadcastStream();
      final first = states.first;

      repository.states.add(const SessionExpired());

      expect(await first, const SessionExpired());
      expect(repository.observeCalls, 1);
    },
  );

  test(
    'ObserveAuthState forwards a deactivation signal as deactivated',
    () async {
      final states = ObserveAuthState(repository)();
      final first = states.first;

      repository.states.add(const SignedInDeactivated());

      expect(await first, const SignedInDeactivated());
    },
  );
}
