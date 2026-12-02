/// A failed API call, carrying the envelope fields the mapper needs.
///
/// A null [statusCode] means there was no response at all (offline, timeout).
class ApiException implements Exception {
  const ApiException({
    this.statusCode,
    this.errorCode,
    this.fieldErrors = const {},
  });

  final int? statusCode;
  final String? errorCode;
  final Map<String, List<String>> fieldErrors;

  @override
  String toString() => 'ApiException(status: $statusCode, code: $errorCode)';
}
