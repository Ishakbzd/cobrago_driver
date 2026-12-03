import 'package:cobrago_driver/core/error/result.dart';
import 'package:cobrago_driver/features/auth_session/domain/auth_repository.dart';
import 'package:cobrago_driver/features/auth_session/domain/device_session.dart';

/// Reads the account's device sessions.
class ListSessions {
  const ListSessions(this._repository);

  final AuthRepository _repository;

  Future<Result<List<DeviceSession>>> call() => _repository.listSessions();
}
