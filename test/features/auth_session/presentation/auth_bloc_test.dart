import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:cobrago_driver/core/error/failure.dart';
import 'package:cobrago_driver/core/error/result.dart';
import 'package:cobrago_driver/features/auth_session/domain/auth_state.dart';
import 'package:cobrago_driver/features/auth_session/domain/observe_auth_state.dart';
import 'package:cobrago_driver/features/auth_session/domain/restore_session.dart';
import 'package:cobrago_driver/features/auth_session/domain/sign_in.dart';
import 'package:cobrago_driver/features/auth_session/domain/sign_out.dart';
import 'package:cobrago_driver/features/auth_session/domain/sign_out_everywhere.dart';
import 'package:cobrago_driver/features/auth_session/presentation/auth_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fake_auth_repository.dart';

AuthBloc _bloc(FakeAuthRepository repository) {
  return AuthBloc(
    restoreSession: RestoreSession(repository),
    signIn: SignIn(repository),
    signOut: SignOut(repository),
    signOutEverywhere: SignOutEverywhere(repository),
    observeAuthState: ObserveAuthState(repository),
  );
}

const _submitted = SignInSubmitted(
  identifier: 'driver@example.com',
  password: 's3cret-pass',
);

void main() {
  late FakeAuthRepository repository;

  setUp(() => repository = FakeAuthRepository());
  tearDown(() => repository.dispose());

  test('the initial state is unknown until restore finishes', () async {
    final bloc = _bloc(repository);

    expect(bloc.state, const AuthUnknown());
    await bloc.close();
  });

  blocTest<AuthBloc, AuthBlocState>(
    'AppStarted emits unknown then signed in when a token exists',
    build: () {
      repository.restoreResult = const SignedInActivated();
      return _bloc(repository);
    },
    act: (bloc) => bloc.add(const AppStarted()),
    expect: () => [const AuthSignedInActivated()],
    verify: (_) => expect(repository.restoreCalls, 1),
  );

  blocTest<AuthBloc, AuthBlocState>(
    'AppStarted emits unknown then signed out when the store is empty',
    build: () => _bloc(repository),
    act: (bloc) => bloc.add(const AppStarted()),
    expect: () => [const AuthSignedOut()],
  );

  blocTest<AuthBloc, AuthBlocState>(
    'SignInSubmitted emits submitting then signed in on success',
    build: () => _bloc(repository),
    act: (bloc) => bloc.add(_submitted),
    expect: () => [const AuthSubmitting(), const AuthSignedInActivated()],
    verify: (_) {
      expect(repository.signInCalls, 1);
      expect(repository.lastIdentifier, 'driver@example.com');
      expect(repository.lastPassword, 's3cret-pass');
    },
  );

  blocTest<AuthBloc, AuthBlocState>(
    'SignInSubmitted emits submitting then a failure carrying '
    'UnauthenticatedFailure on wrong details',
    build: () {
      repository.signInResult = const Failure<void>(UnauthenticatedFailure());
      return _bloc(repository);
    },
    act: (bloc) => bloc.add(_submitted),
    expect: () => [
      const AuthSubmitting(),
      const AuthFailed(UnauthenticatedFailure()),
    ],
  );

  blocTest<AuthBloc, AuthBlocState>(
    'a second SignInSubmitted tap while submitting is dropped',
    build: () {
      repository.signInGate = Completer<void>();
      return _bloc(repository);
    },
    act: (bloc) async {
      bloc.add(_submitted);
      await Future<void>.delayed(Duration.zero);
      bloc.add(_submitted);
      await Future<void>.delayed(Duration.zero);
      repository.signInGate!.complete();
      await Future<void>.delayed(Duration.zero);
    },
    expect: () => [const AuthSubmitting(), const AuthSignedInActivated()],
    verify: (_) => expect(repository.signInCalls, 1),
  );

  blocTest<AuthBloc, AuthBlocState>(
    'a 429 emits the failure state carrying RateLimitedFailure',
    build: () {
      repository.signInResult = const Failure<void>(RateLimitedFailure());
      return _bloc(repository);
    },
    act: (bloc) => bloc.add(_submitted),
    expect: () => [
      const AuthSubmitting(),
      const AuthFailed(RateLimitedFailure()),
    ],
  );

  blocTest<AuthBloc, AuthBlocState>(
    'SignOutRequested emits signed out even when the revoke fails',
    build: () => _bloc(repository),
    act: (bloc) => bloc.add(const SignOutRequested()),
    expect: () => [const AuthSignedOut()],
    verify: (_) => expect(repository.signOutCalls, 1),
  );

  blocTest<AuthBloc, AuthBlocState>(
    'SignOutEverywhereRequested emits signed out on success',
    build: () => _bloc(repository),
    act: (bloc) => bloc.add(const SignOutEverywhereRequested()),
    expect: () => [const AuthSignedOut()],
    verify: (_) => expect(repository.signOutEverywhereCalls, 1),
  );

  blocTest<AuthBloc, AuthBlocState>(
    'SignOutEverywhereRequested emits the failure state when offline',
    build: () {
      repository.signOutEverywhereResult = const Failure<void>(
        NetworkFailure(),
      );
      return _bloc(repository);
    },
    act: (bloc) => bloc.add(const SignOutEverywhereRequested()),
    expect: () => [const AuthFailed(NetworkFailure())],
  );

  blocTest<AuthBloc, AuthBlocState>(
    'SessionExpiredSignalled emits session expired',
    build: () => _bloc(repository),
    act: (bloc) => bloc.add(const SessionExpiredSignalled()),
    expect: () => [const AuthSessionExpired()],
  );

  blocTest<AuthBloc, AuthBlocState>(
    'DeactivatedSignalled emits signed in deactivated',
    build: () => _bloc(repository),
    act: (bloc) => bloc.add(const DeactivatedSignalled()),
    expect: () => [const AuthSignedInDeactivated()],
  );

  blocTest<AuthBloc, AuthBlocState>(
    'expiry and deactivation signals stream into the bloc without a fresh '
    'event',
    build: () => _bloc(repository),
    act: (bloc) async {
      repository.states.add(const SessionExpired());
      await Future<void>.delayed(Duration.zero);
      repository.states.add(const SignedInDeactivated());
      await Future<void>.delayed(Duration.zero);
    },
    expect: () => [const AuthSessionExpired(), const AuthSignedInDeactivated()],
    verify: (_) => expect(repository.observeCalls, 1),
  );
}
