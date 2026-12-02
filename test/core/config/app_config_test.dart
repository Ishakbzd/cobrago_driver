import 'package:cobrago_driver/core/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppConfig.fromMap', () {
    test('reads dev, staging and prod from the defines map', () {
      for (final env in ['dev', 'staging', 'prod']) {
        final config = AppConfig.fromMap({
          'APP_ENV': env,
          'API_BASE_URL': 'https://api.example.com',
        });

        expect(config.environment.name, env);
        expect(config.apiBaseUrl.toString(), 'https://api.example.com');
      }
    });

    test('refuses a missing APP_ENV', () {
      expect(
        () => AppConfig.fromMap({'API_BASE_URL': 'https://api.example.com'}),
        throwsA(isA<ConfigException>()),
      );
    });

    test('refuses an unknown APP_ENV', () {
      expect(
        () => AppConfig.fromMap({
          'APP_ENV': 'production',
          'API_BASE_URL': 'https://api.example.com',
        }),
        throwsA(isA<ConfigException>()),
      );
    });

    test('refuses a missing API_BASE_URL', () {
      expect(
        () => AppConfig.fromMap({'APP_ENV': 'dev'}),
        throwsA(isA<ConfigException>()),
      );
    });

    test('refuses an API_BASE_URL that is not HTTPS', () {
      expect(
        () => AppConfig.fromMap({
          'APP_ENV': 'dev',
          'API_BASE_URL': 'http://api.example.com',
        }),
        throwsA(isA<ConfigException>()),
      );
    });

    test('normalises a trailing slash in API_BASE_URL', () {
      final config = AppConfig.fromMap({
        'APP_ENV': 'dev',
        'API_BASE_URL': 'https://api.example.com/',
      });

      expect(config.apiBaseUrl.toString(), 'https://api.example.com');
    });

    test('exposes the /api/v1/driver prefix exactly once', () {
      final config = AppConfig.fromMap({
        'APP_ENV': 'dev',
        'API_BASE_URL': 'https://api.example.com',
      });

      expect(AppConfig.apiPrefix, '/api/v1/driver');
      expect(
        config.driverApiUri.toString(),
        'https://api.example.com/api/v1/driver',
      );
    });
  });
}
