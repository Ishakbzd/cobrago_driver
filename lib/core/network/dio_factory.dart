import 'package:cobrago_driver/core/config/app_config.dart';
import 'package:cobrago_driver/core/logging/app_logger.dart';
import 'package:cobrago_driver/core/network/envelope_interceptor.dart';
import 'package:cobrago_driver/core/network/logging_interceptor.dart';
import 'package:dio/dio.dart';

/// Builds the one Dio instance of the app.
///
/// The order is fixed by `ARCHITECTURE.md` section 6: auth, idempotency,
/// envelope, logging. T-02 supplies the auth interceptor and T-06 the
/// idempotency one; until then their slots stay empty.
class DioFactory {
  const DioFactory();

  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 20);
  static const Duration sendTimeout = Duration(seconds: 20);

  Dio create({
    required AppConfig config,
    Interceptor? authInterceptor,
    Interceptor? idempotencyInterceptor,
    AppLogger? logger,
  }) {
    final dio = Dio(
      BaseOptions(
        baseUrl: config.driverApiUri.toString(),
        connectTimeout: connectTimeout,
        receiveTimeout: receiveTimeout,
        sendTimeout: sendTimeout,
      ),
    );

    if (authInterceptor != null) {
      dio.interceptors.add(authInterceptor);
    }
    if (idempotencyInterceptor != null) {
      dio.interceptors.add(idempotencyInterceptor);
    }
    dio.interceptors.add(const EnvelopeInterceptor());
    if (logger != null) {
      dio.interceptors.add(LoggingInterceptor(logger: logger));
    }

    return dio;
  }
}
