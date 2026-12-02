import 'package:logger/logger.dart';

/// Keeps every emitted line so a test can assert what was and was not logged.
class CapturingLogOutput extends LogOutput {
  final List<String> lines = [];

  @override
  void output(OutputEvent event) {
    lines.addAll(event.lines);
  }
}
