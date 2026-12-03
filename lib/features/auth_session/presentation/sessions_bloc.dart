import 'package:bloc/bloc.dart';
import 'package:cobrago_driver/core/error/failure.dart';
import 'package:cobrago_driver/core/error/result.dart';
import 'package:cobrago_driver/features/auth_session/domain/device_session.dart';
import 'package:cobrago_driver/features/auth_session/domain/list_sessions.dart';
import 'package:equatable/equatable.dart';

sealed class SessionsEvent extends Equatable {
  const SessionsEvent();

  @override
  List<Object?> get props => const [];
}

final class LoadSessions extends SessionsEvent {
  const LoadSessions();
}

sealed class SessionsState extends Equatable {
  const SessionsState();

  @override
  List<Object?> get props => const [];
}

final class SessionsInitial extends SessionsState {
  const SessionsInitial();
}

final class SessionsLoading extends SessionsState {
  const SessionsLoading();
}

final class SessionsLoaded extends SessionsState {
  const SessionsLoaded(this.sessions);

  final List<DeviceSession> sessions;

  @override
  List<Object?> get props => [sessions];
}

final class SessionsFailed extends SessionsState {
  const SessionsFailed(this.failure);

  final AppFailure failure;

  @override
  List<Object?> get props => [failure];
}

/// The sessions list of `GET /auth/sessions` (DRV-F01 section 3).
class SessionsBloc extends Bloc<SessionsEvent, SessionsState> {
  SessionsBloc({required ListSessions listSessions})
    : _listSessions = listSessions,
      super(const SessionsInitial()) {
    on<LoadSessions>(_onLoadSessions);
  }

  final ListSessions _listSessions;

  Future<void> _onLoadSessions(
    LoadSessions event,
    Emitter<SessionsState> emit,
  ) async {
    emit(const SessionsLoading());
    final result = await _listSessions();
    switch (result) {
      case Success<List<DeviceSession>>(:final value):
        emit(SessionsLoaded(value));
      case Failure<List<DeviceSession>>(:final failure):
        emit(SessionsFailed(failure));
    }
  }
}
