import 'package:drift/drift.dart';
import 'package:drift/native.dart';

part 'outbox_database.g.dart';

/// The persisted outbox rows (`OFFLINE_AND_SYNC.md` section 3).
///
/// `payload` is frozen JSON text: it is written once at enqueue time and never
/// rewritten, so a retry sends the same body.
class OutboxRows extends Table {
  TextColumn get id => text().unique()();

  /// FIFO order. Auto-incrementing and never reused; the row's primary key.
  IntColumn get sequence => integer().autoIncrement()();

  TextColumn get driverId => text()();
  TextColumn get jobType => text()();
  TextColumn get jobId => text()();
  TextColumn get actionType => text()();
  TextColumn get payload => text()();
  TextColumn get mediaPath => text().nullable()();
  TextColumn get idempotencyKey => text()();

  /// One of `pending`, `sending`, `rejected`, `blocked`.
  TextColumn get status => text()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();

  /// UTC milliseconds, or null when the row is due at once.
  IntColumn get nextAttemptAt => integer().nullable()();

  /// UTC milliseconds. Display and ordering only, never a business rule.
  IntColumn get createdAt => integer()();

  /// The failure type name only; never the server message.
  TextColumn get lastFailure => text().nullable()();
}

@DriftDatabase(tables: [OutboxRows])
class OutboxDatabase extends _$OutboxDatabase {
  OutboxDatabase(super.e);

  OutboxDatabase.inMemory() : super(NativeDatabase.memory());

  @override
  int get schemaVersion => 1;
}
