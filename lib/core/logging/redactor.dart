/// Removes secrets from anything that may reach a log sink.
///
/// Redaction by pattern cannot prove a bare identifier is safe, so the request
/// logger also refuses to log bodies, headers and query values.
class Redactor {
  const Redactor();

  static const String marker = '[REDACTED]';

  static final Map<RegExp, String Function(Match)> _rules = {
    RegExp(r'authorization\s*[:=][^\r\n]*', caseSensitive: false): (_) =>
        'Authorization: $marker',
    RegExp(r'bearer\s+\S+', caseSensitive: false): (_) => 'Bearer $marker',
    RegExp(
      r'''\b(token|password|secret)\b"*\s*[:=]\s*"*[^\s,;&"']+''',
      caseSensitive: false,
    ): (match) =>
        '${match.group(1)}: $marker',
    RegExp(r'\+[1-9]\d{6,14}'): (_) => marker,
    RegExp(r'\b\d{3}[-. ]\d{3}[-. ]\d{4}\b'): (_) => marker,
  };

  String redact(String input) {
    var output = input;
    for (final rule in _rules.entries) {
      output = output.replaceAllMapped(rule.key, rule.value);
    }
    return output;
  }
}
