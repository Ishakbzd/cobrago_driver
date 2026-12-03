import 'package:cobrago_driver/features/auth_session/domain/auth_repository.dart';
import 'package:cobrago_driver/features/auth_session/domain/auth_state.dart';

/// The server-driven session transitions: expired and deactivated.
class ObserveAuthState {
  const ObserveAuthState(this._repository);

  final AuthRepository _repository;

  Stream<AuthState> call() => _repository.observeAuthState();
}
