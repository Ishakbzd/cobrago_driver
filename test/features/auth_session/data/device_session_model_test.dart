import 'dart:convert';
import 'dart:io';

import 'package:cobrago_driver/features/auth_session/data/device_session_model.dart';
import 'package:flutter_test/flutter_test.dart';

List<dynamic> _data() {
  final envelope =
      jsonDecode(
            File('test/fixtures/api/auth/sessions.json').readAsStringSync(),
          )
          as Map<String, dynamic>;
  return envelope['data'] as List<dynamic>;
}

void main() {
  test('the session model parses id, name and both instants as UTC', () {
    final model = DeviceSessionModel.fromJson(
      _data().first as Map<String, dynamic>,
    );
    final entity = model.toEntity();

    expect(entity.id, 'session-1');
    expect(entity.name, 'Dispatch tablet');
    expect(entity.createdAt, DateTime.utc(2026, 11, 30, 14, 5));
    expect(entity.createdAt.isUtc, isTrue);
    expect(entity.lastUsedAt, DateTime.utc(2026, 12, 1, 9, 15));
    expect(entity.lastUsedAt!.isUtc, isTrue);
  });

  test('the session model ignores abilities and tolerates an absent '
      'last_used_at', () {
    final raw = _data().last as Map<String, dynamic>;
    expect(raw['abilities'], ['customer']);

    final entity = DeviceSessionModel.fromJson(raw).toEntity();

    expect(entity.id, 'session-2');
    expect(entity.lastUsedAt, isNull);
  });
}
