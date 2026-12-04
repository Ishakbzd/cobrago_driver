import 'dart:io';
import 'dart:math';

import 'package:cobrago_driver/core/config/app_config.dart';
import 'package:cobrago_driver/core/logging/app_logger.dart';
import 'package:cobrago_driver/core/network/auth_interceptor.dart';
import 'package:cobrago_driver/core/network/dio_factory.dart';
import 'package:cobrago_driver/core/network/idempotency_interceptor.dart';
import 'package:cobrago_driver/core/network/session_signals.dart';
import 'package:cobrago_driver/core/storage/token_store.dart';
import 'package:cobrago_driver/core/sync/drift/drift_outbox_store.dart';
import 'package:cobrago_driver/core/sync/drift/outbox_database.dart';
import 'package:cobrago_driver/core/sync/id_generator.dart';
import 'package:cobrago_driver/core/sync/media_files.dart';
import 'package:cobrago_driver/core/sync/outbox.dart';
import 'package:cobrago_driver/core/sync/outbox_action_registry.dart';
import 'package:cobrago_driver/core/sync/outbox_failure_policy.dart';
import 'package:cobrago_driver/core/sync/outbox_retry_policy.dart';
import 'package:cobrago_driver/core/sync/outbox_store.dart';
import 'package:cobrago_driver/core/sync/outbox_ticker.dart';
import 'package:cobrago_driver/core/sync/outbox_worker.dart';
import 'package:cobrago_driver/core/time/clock.dart';
import 'package:cobrago_driver/core/time/iqaluit_time.dart';
import 'package:cobrago_driver/features/auth_session/data/auth_remote_data_source.dart';
import 'package:cobrago_driver/features/auth_session/data/auth_repository_impl.dart';
import 'package:cobrago_driver/features/auth_session/domain/auth_repository.dart';
import 'package:cobrago_driver/features/auth_session/domain/list_sessions.dart';
import 'package:cobrago_driver/features/auth_session/domain/observe_auth_state.dart';
import 'package:cobrago_driver/features/auth_session/domain/restore_session.dart';
import 'package:cobrago_driver/features/auth_session/domain/sign_in.dart';
import 'package:cobrago_driver/features/auth_session/domain/sign_out.dart';
import 'package:cobrago_driver/features/auth_session/domain/sign_out_everywhere.dart';
import 'package:cobrago_driver/features/auth_session/presentation/auth_bloc.dart';
import 'package:cobrago_driver/features/auth_session/presentation/sessions_bloc.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// The one composition root (`ARCHITECTURE.md` section 15).
///
/// Production calls it from `main.dart`; tests pass their own container, a
/// mocked secure store and an outbox directory, so no test depends on global
/// state or a platform channel.
Future<GetIt> configureDependencies({
  AppConfig? config,
  FlutterSecureStorage? secureStorage,
  GetIt? container,
  String? outboxDirectory,
}) async {
  final getIt = container ?? GetIt.instance;
  final appConfig = config ?? AppConfig.fromEnvironment();
  final storage = secureStorage ?? const FlutterSecureStorage();
  final directory =
      outboxDirectory ?? (await getApplicationSupportDirectory()).path;

  // Opened eagerly so a row a crash left `sending` is pending before anything
  // reads the queue (OFFLINE_AND_SYNC.md section 5).
  final outboxDatabase = OutboxDatabase(
    NativeDatabase(File(p.join(directory, 'outbox.sqlite'))),
  );
  final outboxStore = await DriftOutboxStore.open(outboxDatabase);

  getIt
    ..registerSingleton<AppConfig>(appConfig)
    ..registerSingleton<AppLogger>(AppLogger(name: 'driver'))
    ..registerSingleton<FlutterSecureStorage>(storage)
    ..registerSingleton<TokenStore>(TokenStore(storage))
    ..registerSingleton<SessionSignals>(SessionSignals())
    ..registerSingleton<Clock>(const SystemClock())
    ..registerSingleton<IdGenerator>(UuidIdGenerator())
    ..registerSingleton<OutboxDatabase>(
      outboxDatabase,
      dispose: (database) => database.close(),
    )
    ..registerSingleton<OutboxStore>(outboxStore)
    ..registerSingleton<OutboxActionRegistry>(OutboxActionRegistry())
    ..registerSingleton<OutboxFailurePolicy>(const OutboxFailurePolicy())
    ..registerSingleton<MediaFiles>(const LocalMediaFiles())
    ..registerLazySingleton<IqaluitTime>(IqaluitTime.new)
    ..registerLazySingleton<OutboxRetryPolicy>(
      () => OutboxRetryPolicy(random: Random()),
    )
    ..registerLazySingleton<OutboxTickSource>(PeriodicOutboxTicker.new)
    ..registerLazySingleton<Dio>(() {
      return const DioFactory().create(
        config: getIt<AppConfig>(),
        authInterceptor: AuthInterceptor(
          tokenStore: getIt<TokenStore>(),
          signals: getIt<SessionSignals>(),
        ),
        idempotencyInterceptor: const IdempotencyInterceptor(),
        logger: getIt<AppLogger>(),
      );
    })
    ..registerLazySingleton<AuthRemoteDataSource>(
      () => AuthRemoteDataSource(getIt<Dio>()),
    )
    ..registerLazySingleton<AuthRepository>(
      () => AuthRepositoryImpl(
        remote: getIt<AuthRemoteDataSource>(),
        tokenStore: getIt<TokenStore>(),
        signals: getIt<SessionSignals>(),
        idGenerator: getIt<IdGenerator>(),
      ),
    )
    ..registerLazySingleton<SignIn>(() => SignIn(getIt<AuthRepository>()))
    ..registerLazySingleton<SignOut>(() => SignOut(getIt<AuthRepository>()))
    ..registerLazySingleton<SignOutEverywhere>(
      () => SignOutEverywhere(getIt<AuthRepository>()),
    )
    ..registerLazySingleton<ListSessions>(
      () => ListSessions(getIt<AuthRepository>()),
    )
    ..registerLazySingleton<RestoreSession>(
      () => RestoreSession(getIt<AuthRepository>()),
    )
    ..registerLazySingleton<ObserveAuthState>(
      () => ObserveAuthState(getIt<AuthRepository>()),
    )
    ..registerLazySingleton<OutboxWorker>(
      () => OutboxWorker(
        store: getIt<OutboxStore>(),
        registry: getIt<OutboxActionRegistry>(),
        failurePolicy: getIt<OutboxFailurePolicy>(),
        retryPolicy: getIt<OutboxRetryPolicy>(),
        media: getIt<MediaFiles>(),
        clock: getIt<Clock>(),
        logger: getIt<AppLogger>(),
        ticker: getIt<OutboxTickSource>(),
      ),
    )
    ..registerLazySingleton<Outbox>(
      () => Outbox(
        store: getIt<OutboxStore>(),
        registry: getIt<OutboxActionRegistry>(),
        idGenerator: getIt<IdGenerator>(),
        worker: getIt<OutboxWorker>(),
        clock: getIt<Clock>(),
      ),
    )
    ..registerFactory<AuthBloc>(
      () => AuthBloc(
        restoreSession: getIt<RestoreSession>(),
        signIn: getIt<SignIn>(),
        signOut: getIt<SignOut>(),
        signOutEverywhere: getIt<SignOutEverywhere>(),
        observeAuthState: getIt<ObserveAuthState>(),
      ),
    )
    ..registerFactory<SessionsBloc>(
      () => SessionsBloc(listSessions: getIt<ListSessions>()),
    );

  // The worker is registered but stays stopped until the first producer and a
  // known driver id exist (O-18, T-07).

  // A revoke left pending by an offline sign-out is retried once per start
  // (O-4). Best effort; sign-in is never blocked by it.
  await getIt<AuthRepository>().retryPendingRevoke();

  return getIt;
}
