import 'package:cobrago_driver/core/error/result.dart';
import 'package:cobrago_driver/features/auth_session/domain/auth_repository.dart';

/// Signs out of every device. Server first (O-5): when the call fails the
/// session is kept and the failure is reported.
class SignOutEverywhere {
  const SignOutEverywhere(this._repository);

  final AuthRepository _repository;

  Future<Result<void>> call() => _repository.signOutEverywhere();
}
