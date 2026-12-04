import 'package:dio/dio.dart';

/// Copies the caller's `Idempotency-Key` onto a mutating request.
///
/// The key is created once per user action by the producing feature and put
/// in [extraKey]; the interceptor never invents one, so a GET never carries it
/// and an explicit header is left alone (I-22, P-06).
class IdempotencyInterceptor extends Interceptor {
  const IdempotencyInterceptor();

  static const String headerName = 'Idempotency-Key';
  static const String extraKey = 'idempotencyKey';

  static const Set<String> _mutatingMethods = {
    'POST',
    'PUT',
    'PATCH',
    'DELETE',
  };

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) {
    final key = options.extra[extraKey];
    if (key is String &&
        key.isNotEmpty &&
        _mutatingMethods.contains(options.method.toUpperCase()) &&
        !options.headers.containsKey(headerName)) {
      options.headers[headerName] = key;
    }
    handler.next(options);
  }
}
