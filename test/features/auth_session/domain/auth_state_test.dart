import 'package:cobrago_driver/features/auth_session/domain/auth_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AuthState has exactly the four documented states and is sealed', () {
    const states = <AuthState>[
      SignedOut(),
      SignedInActivated(),
      SignedInDeactivated(),
      SessionExpired(),
    ];

    expect(states, hasLength(4));

    // An exhaustive switch only compiles while the class stays sealed and
    // carries exactly these cases.
    for (final state in states) {
      final label = switch (state) {
        SignedOut() => 'signedOut',
        SignedInActivated() => 'signedInActivated',
        SignedInDeactivated() => 'signedInDeactivated',
        SessionExpired() => 'sessionExpired',
      };
      expect(label, isNotEmpty);
    }
  });

  test('AuthState cases compare by value', () {
    expect(const SignedOut(), const SignedOut());
    expect(const SignedInActivated(), const SignedInActivated());
    expect(const SignedInDeactivated(), const SignedInDeactivated());
    expect(const SessionExpired(), const SessionExpired());

    expect(const SignedOut(), isNot(const SignedInActivated()));
    expect(const SignedInDeactivated(), isNot(const SessionExpired()));
  });
}
