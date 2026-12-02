import 'package:cobrago_driver/core/error/error_mapper.dart';
import 'package:cobrago_driver/core/error/failure.dart';
import 'package:cobrago_driver/core/network/api_exception.dart';
import 'package:cobrago_driver/core/network/envelope.dart';
import 'package:dio/dio.dart';

/// Maps a Dio error to a domain failure. The single place that unwraps the
/// exception the envelope interceptor attaches.
class DioErrorMapper {
  const DioErrorMapper({ErrorMapper mapper = const ErrorMapper()})
    : _mapper = mapper;

  final ErrorMapper _mapper;

  AppFailure map(DioException error) {
    final attached = error.error;
    if (attached is ApiException) {
      return _fromException(attached);
    }

    final response = error.response;
    if (response == null) return const NetworkFailure();

    try {
      Envelope.fromResponse(
        statusCode: response.statusCode ?? 0,
        body: response.data,
      );
    } on ApiException catch (api) {
      return _fromException(api);
    }

    return _mapper.map(statusCode: response.statusCode);
  }

  AppFailure _fromException(ApiException exception) {
    return _mapper.map(
      statusCode: exception.statusCode,
      errorCode: exception.errorCode,
      fieldErrors: exception.fieldErrors,
    );
  }
}
