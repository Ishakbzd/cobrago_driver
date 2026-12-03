import 'package:cobrago_driver/features/auth_session/domain/device_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('DeviceSession keeps id, name and the created and last-used '
      'instants as UTC', () {
    final session = DeviceSession(
      id: 'session-1',
      name: 'Dispatch tablet',
      // 14:05 at UTC-05:00 is 19:05 UTC.
      createdAt: DateTime.parse('2026-11-30T14:05:00-05:00'),
      lastUsedAt: DateTime.parse('2026-12-01T04:15:00-05:00'),
    );

    expect(session.id, 'session-1');
    expect(session.name, 'Dispatch tablet');
    expect(session.createdAt, DateTime.utc(2026, 11, 30, 19, 5));
    expect(session.createdAt.isUtc, isTrue);
    expect(session.lastUsedAt, DateTime.utc(2026, 12, 1, 9, 15));
    expect(session.lastUsedAt!.isUtc, isTrue);
  });

  test('DeviceSession compares by value', () {
    DeviceSession build() => DeviceSession(
      id: 'session-1',
      name: 'Dispatch tablet',
      createdAt: DateTime.utc(2026, 11, 30, 19, 5),
    );

    expect(build(), build());
    expect(
      build(),
      isNot(
        DeviceSession(
          id: 'session-2',
          name: 'Dispatch tablet',
          createdAt: DateTime.utc(2026, 11, 30, 19, 5),
        ),
      ),
    );
  });
}
