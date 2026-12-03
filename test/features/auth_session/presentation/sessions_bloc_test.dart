import 'package:bloc_test/bloc_test.dart';
import 'package:cobrago_driver/core/error/failure.dart';
import 'package:cobrago_driver/core/error/result.dart';
import 'package:cobrago_driver/features/auth_session/domain/device_session.dart';
import 'package:cobrago_driver/features/auth_session/domain/list_sessions.dart';
import 'package:cobrago_driver/features/auth_session/presentation/sessions_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fake_auth_repository.dart';

void main() {
  late FakeAuthRepository repository;

  setUp(() => repository = FakeAuthRepository());
  tearDown(() => repository.dispose());

  final sessions = [
    DeviceSession(
      id: 'session-1',
      name: 'Dispatch tablet',
      createdAt: DateTime.utc(2026, 11, 30, 14, 5),
    ),
  ];

  blocTest<SessionsBloc, SessionsState>(
    'LoadSessions emits loading then the list',
    build: () {
      repository.listSessionsResult = Success<List<DeviceSession>>(sessions);
      return SessionsBloc(listSessions: ListSessions(repository));
    },
    act: (bloc) => bloc.add(const LoadSessions()),
    expect: () => [
      const SessionsLoading(),
      SessionsLoaded(sessions),
    ],
    verify: (_) => expect(repository.listSessionsCalls, 1),
  );

  blocTest<SessionsBloc, SessionsState>(
    'LoadSessions emits loading then the failure on a network error',
    build: () {
      repository.listSessionsResult = const Failure<List<DeviceSession>>(
        NetworkFailure(),
      );
      return SessionsBloc(listSessions: ListSessions(repository));
    },
    act: (bloc) => bloc.add(const LoadSessions()),
    expect: () => [
      const SessionsLoading(),
      const SessionsFailed(NetworkFailure()),
    ],
  );
}
