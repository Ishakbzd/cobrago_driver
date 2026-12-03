import 'package:cobrago_driver/core/time/iqaluit_time.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a UTC instant is shown on the Iqaluit wall clock', () {
    final time = IqaluitTime();

    expect(
      time.format(DateTime.utc(2026, 12, 1, 9, 15)),
      'Dec 1, 2026, 4:15 AM',
    );
  });

  test('summer and winter use the Iqaluit daylight-saving offsets', () {
    final time = IqaluitTime();

    expect(
      time.format(DateTime.utc(2026, 7, 1, 12)),
      'Jul 1, 2026, 8:00 AM',
    );
    expect(
      time.format(DateTime.utc(2026, 12, 1, 12)),
      'Dec 1, 2026, 7:00 AM',
    );
  });
}
