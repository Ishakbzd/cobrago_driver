import 'package:cobrago_driver/core/network/api_exception.dart';
import 'package:cobrago_driver/core/network/envelope.dart';
import 'package:dio/dio.dart';

/// Turns the Dio error into the envelope's [ApiException] and replaces it.
///
/// The caller never unwraps a DioException itself; the error mapper does.
class EnvelopeInterceptor extends Interceptor {
  const EnvelopeInterceptor();

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    final envelope = Envelope.fromResponse(
      statusCode: response.statusCode ?? 0,
      body: response.data,
    );

    response.data = envelope.data;
    response.extra['meta'] = envelope.meta;
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final response = err.response;

    if (response == null) {
      handler.reject(
        DioException(
          requestOptions: err.requestOptions,
          type: err.type,
          error: const ApiException(),
        ),
      );
      return;
    }

    handler.reject(
      DioException(
        requestOptions: err.requestOptions,
        response: response,
        type: DioExceptionType.badResponse,
        error: _apiException(response),
      ),
    );
  }

  ApiException _apiException(Response<dynamic> response) {
    try {
      Envelope.fromResponse(
        statusCode: response.statusCode ?? 0,
        body: response.data,
      );
      return ApiException(statusCode: response.statusCode);
    } on ApiException catch (error) {
      return error;
    }
  }
}
