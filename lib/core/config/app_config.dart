/// Build-time environment. Values come from `--dart-define-from-file`.
enum AppEnvironment {
  dev,
  staging,
  prod
  ;

  static AppEnvironment parse(String raw) {
    return switch (raw) {
      'dev' => AppEnvironment.dev,
      'staging' => AppEnvironment.staging,
      'prod' => AppEnvironment.prod,
      _ => throw ConfigException(
        'Unknown APP_ENV "$raw". Expected dev, staging or prod.',
      ),
    };
  }
}

/// Thrown when the build-time configuration is missing or invalid.
class ConfigException implements Exception {
  const ConfigException(this.message);

  final String message;

  @override
  String toString() => 'ConfigException: $message';
}

/// Build-time configuration for the Driver app.
///
/// Production code uses the environment factory; tests use the map factory.
class AppConfig {
  const AppConfig._({
    required this.environment,
    required this.apiBaseUrl,
  });

  factory AppConfig.fromMap(Map<String, String> map) {
    final envRaw = map['APP_ENV'];
    if (envRaw == null || envRaw.isEmpty) {
      throw const ConfigException('APP_ENV is required.');
    }
    final environment = AppEnvironment.parse(envRaw);

    final urlRaw = map['API_BASE_URL'];
    if (urlRaw == null || urlRaw.isEmpty) {
      throw const ConfigException('API_BASE_URL is required.');
    }

    final uri = Uri.tryParse(urlRaw);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      throw const ConfigException('API_BASE_URL must be an https origin.');
    }

    final normalised = uri.replace(path: '');

    return AppConfig._(
      environment: environment,
      apiBaseUrl: normalised,
    );
  }

  factory AppConfig.fromEnvironment() {
    return AppConfig.fromMap({
      'APP_ENV': const String.fromEnvironment('APP_ENV'),
      'API_BASE_URL': const String.fromEnvironment('API_BASE_URL'),
    });
  }

  final AppEnvironment environment;
  final Uri apiBaseUrl;

  static const String apiPrefix = '/api/v1/driver';

  Uri get driverApiUri => apiBaseUrl.replace(path: apiPrefix);

  bool get isDev => environment == AppEnvironment.dev;
}
