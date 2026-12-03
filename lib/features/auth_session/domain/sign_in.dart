import 'package:cobrago_driver/core/error/result.dart';
import 'package:cobrago_driver/features/auth_session/domain/auth_repository.dart';

/// Signs in with an email or E.164 phone and a password.
///
/// The identifier is one field, email or phone (I-23); the use case does not
/// interpret it. Storing the token is the repository's job.
class SignIn {
  const SignIn(this._repository);

  final AuthRepository _repository;

  Future<Result<void>> call({
    required String identifier,
    required String password,
  }) {
    return _repository.signIn(identifier: identifier, password: password);
  }
}
