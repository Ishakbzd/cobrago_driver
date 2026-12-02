import 'package:cobrago_driver/core/network/api_exception.dart';

/// The response envelope of I-17: `success`, `message`, `data`, `meta`,
/// `error_code`, `errors`.
///
/// The factory returns only a successful envelope. Anything else throws an
/// [ApiException] carrying what the error mapper needs.
class Envelope {
  const Envelope({required this.data, this.meta});

  factory Envelope.fromResponse({
    required int statusCode,
    required Object? body,
  }) {
    if (body is! Map<String, dynamic>) {
      throw ApiException(statusCode: statusCode);
    }

    if (body['success'] != true) {
      throw ApiException(
        statusCode: statusCode,
        errorCode: body['error_code'] as String?,
        fieldErrors: _fieldErrors(body['errors']),
      );
    }

    final meta = body['meta'];

    return Envelope(
      data: body['data'],
      meta: meta is Map<String, dynamic> ? meta : null,
    );
  }

  final Object? data;
  final Map<String, dynamic>? meta;

  /// The `errors` object shape is not fixed by the approved documents.
  /// A per-field list or a single string is accepted; anything else is skipped.
  static Map<String, List<String>> _fieldErrors(Object? raw) {
    if (raw is! Map<String, dynamic>) return const {};

    final result = <String, List<String>>{};
    raw.forEach((key, value) {
      if (value is List) {
        result[key] = value.map((item) => '$item').toList();
      } else if (value is String) {
        result[key] = [value];
      }
    });
    return result;
  }
}
