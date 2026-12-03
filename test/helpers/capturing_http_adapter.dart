import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Returns a fixed status and JSON body and remembers the request it got, so
/// a test can assert what the interceptor chain actually sent.
class CapturingHttpAdapter implements HttpClientAdapter {
  CapturingHttpAdapter({required this.statusCode, required this.body});

  final int statusCode;
  final Object body;
  RequestOptions? lastRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    return ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
