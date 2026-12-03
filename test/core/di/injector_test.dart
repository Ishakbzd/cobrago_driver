import 'package:cobrago_driver/core/config/app_config.dart';
import 'package:cobrago_driver/core/di/injector.dart';
import 'package:cobrago_driver/core/network/auth_interceptor.dart';
import 'package:cobrago_driver/core/network/envelope_interceptor.dart';
import 'package:cobrago_driver/core/network/logging_interceptor.dart';
import 'package:cobrago_driver/core/storage/token_store.dart';
import 'package:cobrago_driver/core/time/iqaluit_time.dart';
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
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';

class MockSecureStorage extends Mock implements FlutterSecureStorage {}

AppConfig _config() => AppConfig.fromMap({
  'APP_ENV': 'dev',
  'API_BASE_URL': 'https://api.example.com',
});

void main() {
  late MockSecureStorage storage;
  late GetIt container;

  setUp(() {
    storage = MockSecureStorage();
    when(
      () => storage.read(key: any(named: 'key')),
    ).thenAnswer((_) async => null);
    container = GetIt.asNewInstance();
  });

  tearDown(() => container.reset());

  test('bootstrap registers the token store, Dio, the auth repository and '
      'both blocs', () async {
    await configureDependencies(
      config: _config(),
      secureStorage: storage,
      container: container,
    );

    expect(container.isRegistered<TokenStore>(), isTrue);
    expect(container.isRegistered<Dio>(), isTrue);
    expect(container.isRegistered<AuthRepository>(), isTrue);
    expect(container.isRegistered<SignIn>(), isTrue);
    expect(container.isRegistered<SignOut>(), isTrue);
    expect(container.isRegistered<SignOutEverywhere>(), isTrue);
    expect(container.isRegistered<ListSessions>(), isTrue);
    expect(container.isRegistered<RestoreSession>(), isTrue);
    expect(container.isRegistered<ObserveAuthState>(), isTrue);
    expect(container.isRegistered<AuthBloc>(), isTrue);
    expect(container.isRegistered<SessionsBloc>(), isTrue);
    expect(container.isRegistered<IqaluitTime>(), isTrue);
  });

  test('bootstrap retries a pending sign-out revoke once', () async {
    await configureDependencies(
      config: _config(),
      secureStorage: storage,
      container: container,
    );

    expect(container.isRegistered<TokenStore>(), isTrue);
    verify(
      () => storage.read(key: TokenStore.pendingRevokeKey),
    ).called(1);
  });

  test('the registered Dio keeps the documented base URL and interceptor '
      'order', () async {
    await configureDependencies(
      config: _config(),
      secureStorage: storage,
      container: container,
    );

    final dio = container<Dio>();

    expect(dio.options.baseUrl, 'https://api.example.com/api/v1/driver');

    final chain = dio.interceptors;
    final auth = chain.indexWhere((i) => i is AuthInterceptor);
    final envelope = chain.indexWhere((i) => i is EnvelopeInterceptor);
    final logging = chain.indexWhere((i) => i is LoggingInterceptor);
    expect(auth, isNonNegative);
    expect(auth, lessThan(envelope));
    expect(envelope, lessThan(logging));
  });
}
