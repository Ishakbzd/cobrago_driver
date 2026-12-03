import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:cobrago_driver/core/error/failure.dart';
import 'package:cobrago_driver/core/error/result.dart';
import 'package:cobrago_driver/features/auth_session/domain/auth_state.dart';
import 'package:cobrago_driver/features/auth_session/domain/observe_auth_state.dart';
import 'package:cobrago_driver/features/auth_session/domain/restore_session.dart';
import 'package:cobrago_driver/features/auth_session/domain/sign_in.dart';
import 'package:cobrago_driver/features/auth_session/domain/sign_out.dart';
import 'package:cobrago_driver/features/auth_session/domain/sign_out_everywhere.dart';
import 'package:equatable/equatable.dart';

/// Events of the sign-in and session flow, `DRV-F01` section 6.
sealed class AuthBlocEvent extends Equatable {
  const AuthBlocEvent();

  @override
  List<Object?> get props => const [];
}

final class AppStarted extends AuthBlocEvent {
  const AppStarted();
}

final class SignInSubmitted extends AuthBlocEvent {
  const SignInSubmitted({required this.identifier, required this.password});

  final String identifier;
  final String password;

  @override
  List<Object?> get props => [identifier, password];
}

final class SignOutRequested extends AuthBlocEvent {
  const SignOutRequested();
}

final class SignOutEverywhereRequested extends AuthBlocEvent {
  const SignOutEverywhereRequested();
}

final class SessionExpiredSignalled extends AuthBlocEvent {
  const SessionExpiredSignalled();
}

final class DeactivatedSignalled extends AuthBlocEvent {
  const DeactivatedSignalled();
}

/// States of the sign-in and session flow.
///
/// The names carry the `Auth` prefix because the domain already owns
/// `SignedOut`, `SignedInActivated`, `SignedInDeactivated` and
/// `SessionExpired` (`Architecture.md` section 10). A failure carries a
/// domain `AppFailure`, never a string.
sealed class AuthBlocState extends Equatable {
  const AuthBlocState();

  @override
  List<Object?> get props => const [];
}

/// The store has not been read yet; a guard must not route on a guess.
final class AuthUnknown extends AuthBlocState {
  const AuthUnknown();
}

final class AuthSignedOut extends AuthBlocState {
  const AuthSignedOut();
}

final class AuthSubmitting extends AuthBlocState {
  const AuthSubmitting();
}

final class AuthSignedInActivated extends AuthBlocState {
  const AuthSignedInActivated();
}

final class AuthSignedInDeactivated extends AuthBlocState {
  const AuthSignedInDeactivated();
}

final class AuthSessionExpired extends AuthBlocState {
  const AuthSessionExpired();
}

final class AuthFailed extends AuthBlocState {
  const AuthFailed(this.failure);

  final AppFailure failure;

  @override
  List<Object?> get props => [failure];
}

/// The sign-in, sign-out and server-signal flow. The router guard reads this
/// Bloc only (T-03); it holds no `BuildContext` and navigates nothing.
class AuthBloc extends Bloc<AuthBlocEvent, AuthBlocState> {
  AuthBloc({
    required RestoreSession restoreSession,
    required SignIn signIn,
    required SignOut signOut,
    required SignOutEverywhere signOutEverywhere,
    required ObserveAuthState observeAuthState,
  }) : _restoreSession = restoreSession,
       _signIn = signIn,
       _signOut = signOut,
       _signOutEverywhere = signOutEverywhere,
       super(const AuthUnknown()) {
    on<AppStarted>(_onAppStarted);
    // A double tap must not sign in twice (T-IDEM-02).
    on<SignInSubmitted>(_onSignInSubmitted, transformer: droppable());
    on<SignOutRequested>(_onSignOutRequested);
    on<SignOutEverywhereRequested>(_onSignOutEverywhereRequested);
    on<SessionExpiredSignalled>(
      (_, emit) => emit(const AuthSessionExpired()),
    );
    on<DeactivatedSignalled>(
      (_, emit) => emit(const AuthSignedInDeactivated()),
    );

    _signals = observeAuthState().listen(_onServerState);
  }

  final RestoreSession _restoreSession;
  final SignIn _signIn;
  final SignOut _signOut;
  final SignOutEverywhere _signOutEverywhere;
  late final StreamSubscription<AuthState> _signals;

  void _onServerState(AuthState state) {
    if (isClosed) return;
    if (state is SessionExpired) add(const SessionExpiredSignalled());
    if (state is SignedInDeactivated) add(const DeactivatedSignalled());
  }

  Future<void> _onAppStarted(
    AppStarted event,
    Emitter<AuthBlocState> emit,
  ) async {
    emit(_fromDomain(await _restoreSession()));
  }

  Future<void> _onSignInSubmitted(
    SignInSubmitted event,
    Emitter<AuthBlocState> emit,
  ) async {
    emit(const AuthSubmitting());
    final result = await _signIn(
      identifier: event.identifier,
      password: event.password,
    );
    switch (result) {
      case Success<void>():
        emit(const AuthSignedInActivated());
      case Failure<void>(:final failure):
        emit(AuthFailed(failure));
    }
  }

  Future<void> _onSignOutRequested(
    SignOutRequested event,
    Emitter<AuthBlocState> emit,
  ) async {
    // Sign-out always succeeds locally (DRV-F01 section 7).
    await _signOut();
    emit(const AuthSignedOut());
  }

  Future<void> _onSignOutEverywhereRequested(
    SignOutEverywhereRequested event,
    Emitter<AuthBlocState> emit,
  ) async {
    final result = await _signOutEverywhere();
    switch (result) {
      case Success<void>():
        emit(const AuthSignedOut());
      case Failure<void>(:final failure):
        emit(AuthFailed(failure));
    }
  }

  AuthBlocState _fromDomain(AuthState state) {
    return switch (state) {
      SignedOut() => const AuthSignedOut(),
      SignedInActivated() => const AuthSignedInActivated(),
      SignedInDeactivated() => const AuthSignedInDeactivated(),
      SessionExpired() => const AuthSessionExpired(),
    };
  }

  @override
  Future<void> close() async {
    await _signals.cancel();
    return super.close();
  }
}
