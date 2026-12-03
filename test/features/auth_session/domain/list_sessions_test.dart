import 'package:cobrago_driver/core/error/failure.dart';
import 'package:cobrago_driver/core/error/result.dart';
import 'package:cobrago_driver/features/auth_session/domain/device_session.dart';
import 'package:cobrago_driver/features/auth_session/domain/list_sessions.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fake_auth_repository.dart';

void main() {
  late FakeAuthRepository repository;

  setUp(() => repository = FakeAuthRepository());
  tearDown(() => repository.dispose());

  test('ListSessions returns the sessions unchanged', () async {
    final sessions = [
      DeviceSession(
        id: 'session-1',
        name: 'Dispatch tablet',
        createdAt: DateTime.utc(2026, 11, 30, 19, 5),
      ),
    ];
    repository.listSessionsResult = Success<List<DeviceSession>>(sessions);

    final result = await ListSessions(repository)();

    expect(repository.listSessionsCalls, 1);
    expect(result, Success<List<DeviceSession>>(sessions));
  });

  test('ListSessions returns the failure unchanged', () async {
    repository.listSessionsResult = const Failure<List<DeviceSession>>(
      NetworkFailure(),
    );

    final result = await ListSessions(repository)();

    expect(result, const Failure<List<DeviceSession>>(NetworkFailure()));
  });
}
