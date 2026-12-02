import 'package:cobrago_driver/core/logging/app_logger.dart';
import 'package:cobrago_driver/core/time/clock.dart';
import 'package:dio/dio.dart';

/// Logs method, path and status. Never headers, bodies or query values.
class LoggingInterceptor extends Interceptor {
  LoggingInterceptor({
    required AppLogger logger,
    Clock clock = const SystemClock(),
  }) : _logger = logger,
       _clock = clock;

  final AppLogger _logger;
  final Clock _clock;
  final Map<RequestOptions, DateTime> _starts = {};

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    _starts[options] = _clock.now();
    _logger.info('${options.method} ${options.path}');
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    final options = response.requestOptions;
    _logger.info(
      '${options.method} ${options.path} ${response.statusCode} '
      '${_elapsed(options)}ms',
    );
    _starts.remove(options);
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final options = err.requestOptions;
    final status = err.response?.statusCode;
    _logger.warn(
      '${options.method} ${options.path} ${status ?? 'no response'} '
      '${_elapsed(options)}ms',
    );
    _starts.remove(options);
    handler.next(err);
  }

  int _elapsed(RequestOptions options) {
    final start = _starts[options];
    if (start == null) return 0;
    return _clock.since(start).inMilliseconds;
  }
}
