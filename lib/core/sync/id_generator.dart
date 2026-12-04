import 'package:uuid/uuid.dart';

/// Creates outbox row ids and idempotency keys.
///
/// Injected everywhere an id is needed, so nothing calls [Uuid] or `Random`
/// directly (`TDD_STRATEGY.md` section 5).
abstract interface class IdGenerator {
  /// A fresh row id.
  String newId();

  /// A fresh `Idempotency-Key`, created once per user action (I-22).
  String newKey();
}

/// UUID v4: 36 characters, well under the backend's 100-character limit.
class UuidIdGenerator implements IdGenerator {
  UuidIdGenerator([Uuid? uuid]) : _uuid = uuid ?? const Uuid();

  final Uuid _uuid;

  @override
  String newId() => _uuid.v4();

  @override
  String newKey() => _uuid.v4();
}
