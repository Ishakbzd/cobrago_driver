import 'package:cobrago_driver/core/logging/redactor.dart';
import 'package:logger/logger.dart';

/// Level filter: everything below the configured level is dropped.
class _MinLevelFilter extends LogFilter {
  _MinLevelFilter(this.minimum);

  final Level minimum;

  @override
  bool shouldLog(LogEvent event) => event.level.value >= minimum.value;
}

enum AppLogLevel {
  debug(Level.debug),
  info(Level.info),
  warning(Level.warning),
  error(Level.error)
  ;

  const AppLogLevel(this.level);

  final Level level;
}

/// The app logger. Every message goes through [Redactor] first.
///
/// Never log a body, a header or a query value; the request logger does not.
class AppLogger {
  AppLogger({
    required String name,
    AppLogLevel level = AppLogLevel.info,
    LogOutput? output,
  }) : _redactor = const Redactor(),
       _logger = Logger(
         filter: _MinLevelFilter(level.level),
         printer: SimplePrinter(colors: false),
         output: output,
       ),
       _name = name;

  final Redactor _redactor;
  final Logger _logger;
  final String _name;

  void debug(String message) => _logger.d(_line(message));

  void info(String message) => _logger.i(_line(message));

  void warn(String message, [Object? error, StackTrace? stackTrace]) {
    _logger.w(_line(message), error: _redacted(error), stackTrace: stackTrace);
  }

  void error(String message, [Object? error, StackTrace? stackTrace]) {
    _logger.e(_line(message), error: _redacted(error), stackTrace: stackTrace);
  }

  String _line(String message) => '[$_name] ${_redactor.redact(message)}';

  Object? _redacted(Object? value) {
    if (value == null) return null;
    if (value is String) return _redactor.redact(value);
    return _redactor.redact('$value');
  }
}
