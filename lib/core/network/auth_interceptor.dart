import 'package:cobrago_driver/core/network/session_signals.dart';
import 'package:cobrago_driver/core/storage/token_store.dart';
import 'package:dio/dio.dart';

/// Adds the stored bearer token and reports the session transitions.
///
/// `ARCHITECTURE.md` section 6: tokens are never refreshed (I-23). A 401 on a
/// protected route signals expiry; a 403 signals a deactivated account
/// (Q-021, O-2). `POST /auth/login` carries no token and a 401 there only
/// means wrong details (DRV-F01 section 8), so it is exempt from both.
///
/// An explicit `Authorization` header is left alone: sign-out sends the token
/// it just cleared from the store.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required TokenStore tokenStore,
    required SessionSignals signals,
  }) : _tokenStore = tokenStore,
       _signals = signals;

  static const String loginPath = '/auth/login';

  final TokenStore _tokenStore;
  final SessionSignals _signals;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (_isLogin(options)) {
      handler.next(options);
      return;
    }

    if (!options.headers.containsKey('Authorization')) {
      final token = await _tokenStore.readToken();
      if (token != null) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final status = err.response?.statusCode;
    if (!_isLogin(err.requestOptions)) {
      if (status == 401) _signals.emit(SessionSignal.expired);
      if (status == 403) _signals.emit(SessionSignal.deactivated);
    }
    handler.next(err);
  }

  bool _isLogin(RequestOptions options) =>
      options.uri.path.endsWith(loginPath);
}
