import 'package:cobrago_driver/core/logging/app_logger.dart';
import 'package:cobrago_driver/core/logging/redactor.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/capturing_log_output.dart';

void main() {
  const redactor = Redactor();

  test('a bearer token is replaced by the redaction marker', () {
    final redacted = redactor.redact(
      'Authorization: Bearer eyJhbGciOiJIUzI1NiJ9.payload.signature',
    );

    expect(redacted, contains(Redactor.marker));
    expect(redacted, isNot(contains('eyJhbGciOiJIUzI1NiJ9')));
  });

  test('token and password map entries are redacted', () {
    final redacted = redactor.redact(
      '{"token":"abc123","password":"hunter2","driver":"ok"}',
    );

    expect(redacted, isNot(contains('abc123')));
    expect(redacted, isNot(contains('hunter2')));
    expect(redacted, contains('driver'));
  });

  test('an E.164 phone number is redacted', () {
    final redacted = redactor.redact('Calling +16135550123 for the customer');

    expect(redacted, isNot(contains('+16135550123')));
    expect(redacted, contains(Redactor.marker));
  });

  test('a log line below the configured level is not emitted', () {
    final output = CapturingLogOutput();

    AppLogger(name: 'test', level: AppLogLevel.warning, output: output)
      ..info('should not appear')
      ..warn('should appear');

    expect(output.lines.join('\n'), isNot(contains('should not appear')));
    expect(output.lines.join('\n'), contains('should appear'));
  });

  test('a token passed as an error is redacted', () {
    final output = CapturingLogOutput();

    AppLogger(name: 'test', output: output).error(
      'request failed',
      Exception('Authorization: Bearer secret-token-value'),
    );

    expect(output.lines.join('\n'), isNot(contains('secret-token-value')));
  });
}
