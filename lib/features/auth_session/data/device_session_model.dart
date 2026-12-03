import 'package:cobrago_driver/features/auth_session/domain/device_session.dart';

/// One element of `GET /auth/sessions`.
///
/// `abilities` is not parsed: the documented enum lists only `customer`, the
/// Q-012 shape gap, and the driver never needs it to display a session.
class DeviceSessionModel {
  DeviceSessionModel({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.lastUsedAt,
  });

  factory DeviceSessionModel.fromJson(Map<String, dynamic> json) {
    return DeviceSessionModel(
      id: json['id'] as String,
      name: json['name'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      lastUsedAt: switch (json['last_used_at']) {
        final String raw => DateTime.parse(raw),
        _ => null,
      },
    );
  }

  final String id;
  final String name;
  final DateTime createdAt;
  final DateTime? lastUsedAt;

  DeviceSession toEntity() {
    return DeviceSession(
      id: id,
      name: name,
      createdAt: createdAt,
      lastUsedAt: lastUsedAt,
    );
  }
}
