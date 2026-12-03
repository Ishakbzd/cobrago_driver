import 'package:cobrago_driver/core/error/result.dart';
import 'package:cobrago_driver/features/auth_session/domain/auth_repository.dart';

/// Signs out of this device. Always succeeds locally (DRV-F01 section 7).
///
/// The repository clears the stored token before it attempts the server
/// revoke, so a driver with no signal is signed out at once (AC-4).
class SignOut {
  const SignOut(this._repository);

  final AuthRepository _repository;

  Future<Result<void>> call() => _repository.signOut();
}
