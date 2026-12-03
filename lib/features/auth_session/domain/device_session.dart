import 'package:equatable/equatable.dart';

/// One of this account's device sessions, from `GET /auth/sessions`.
///
/// `abilities` is deliberately not modelled: the documented enum lists only
/// `customer`, which is the Q-012 shape gap, and the driver token carries the
/// `driver` ability only (BR-091).
class DeviceSession extends Equatable {
  DeviceSession({
    required this.id,
    required this.name,
    required DateTime createdAt,
    DateTime? lastUsedAt,
  }) : createdAt = createdAt.toUtc(),
       lastUsedAt = lastUsedAt?.toUtc();

  final String id;
  final String name;
  final DateTime createdAt;
  final DateTime? lastUsedAt;

  @override
  List<Object?> get props => [id, name, createdAt, lastUsedAt];
}
