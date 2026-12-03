import 'package:cobrago_driver/features/auth_session/domain/list_sessions.dart';
import 'package:cobrago_driver/features/auth_session/domain/observe_auth_state.dart';
import 'package:cobrago_driver/features/auth_session/domain/restore_session.dart';
import 'package:cobrago_driver/features/auth_session/domain/sign_in.dart';
import 'package:cobrago_driver/features/auth_session/domain/sign_out.dart';
import 'package:cobrago_driver/features/auth_session/domain/sign_out_everywhere.dart';
import 'package:cobrago_driver/features/auth_session/presentation/auth_bloc.dart';
import 'package:cobrago_driver/features/auth_session/presentation/sessions_bloc.dart';

import 'fake_auth_repository.dart';

/// An `AuthBloc` wired to the fake repository.
AuthBloc buildTestAuthBloc(FakeAuthRepository repository) {
  return AuthBloc(
    restoreSession: RestoreSession(repository),
    signIn: SignIn(repository),
    signOut: SignOut(repository),
    signOutEverywhere: SignOutEverywhere(repository),
    observeAuthState: ObserveAuthState(repository),
  );
}

/// A `SessionsBloc` wired to the fake repository.
SessionsBloc buildTestSessionsBloc(FakeAuthRepository repository) {
  return SessionsBloc(listSessions: ListSessions(repository));
}
