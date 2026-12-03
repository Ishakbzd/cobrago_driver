import 'package:cobrago_driver/core/config/app_config.dart';
import 'package:cobrago_driver/core/logging/app_logger.dart';
import 'package:cobrago_driver/core/network/auth_interceptor.dart';
import 'package:cobrago_driver/core/network/dio_factory.dart';
import 'package:cobrago_driver/core/network/session_signals.dart';
import 'package:cobrago_driver/core/storage/token_store.dart';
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
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';

/// The one composition root (`ARCHITECTURE.md` section 15).
///
/// Production calls it from `main.dart`; tests pass their own container and a
/// mocked secure store, so no test depends on global state.
Future<GetIt> configureDependencies({
  AppConfig? config,
  FlutterSecureStorage? secureStorage,
  GetIt? container,
}) async {
  final getIt = container ?? GetIt.instance;
  final appConfig = config ?? AppConfig.fromEnvironment();
  final storage = secureStorage ?? const FlutterSecureStorage();

  getIt
    ..registerSingleton<AppConfig>(appConfig)
    ..registerSingleton<AppLogger>(AppLogger(name: 'driver'))
    ..registerSingleton<FlutterSecureStorage>(storage)
    ..registerSingleton<TokenStore>(TokenStore(storage))
    ..registerSingleton<SessionSignals>(SessionSignals())
    ..registerLazySingleton<IqaluitTime>(IqaluitTime.new)
    ..registerLazySingleton<Dio>(() {
      return const DioFactory().create(
        config: getIt<AppConfig>(),
        authInterceptor: AuthInterceptor(
          tokenStore: getIt<TokenStore>(),
          signals: getIt<SessionSignals>(),
        ),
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

  // A revoke left pending by an offline sign-out is retried once per start
  // (O-4). Best effort; sign-in is never blocked by it.
  await getIt<AuthRepository>().retryPendingRevoke();

  return getIt;
}
