import 'package:cobrago_driver/features/auth_session/domain/auth_repository.dart';
import 'package:cobrago_driver/features/auth_session/domain/auth_state.dart';

/// Reports the session held in secure storage at start-up, without a call.
class RestoreSession {
  const RestoreSession(this._repository);

  final AuthRepository _repository;

  Future<AuthState> call() => _repository.restoreSession();
}
