import 'dart:convert';

import 'package:cobrago_driver/core/sync/drift/outbox_database.dart';
import 'package:cobrago_driver/core/sync/outbox_action.dart';
import 'package:cobrago_driver/core/sync/outbox_store.dart';
import 'package:drift/drift.dart';

/// The drift implementation of [OutboxStore] (`OFFLINE_AND_SYNC.md` 3 to 7).
class DriftOutboxStore implements OutboxStore {
  DriftOutboxStore(this._database);

  /// Opens the store and returns any row a crash left `sending` to `pending`.
  static Future<DriftOutboxStore> open(OutboxDatabase database) async {
    final store = DriftOutboxStore(database);
    await store.recoverSending();
    return store;
  }

  final OutboxDatabase _database;

  @override
  Future<void> insert(OutboxAction action) async {
    await _database
        .into(_database.outboxRows)
        .insert(
          OutboxRowsCompanion.insert(
            id: action.id,
            driverId: action.driverId,
            jobType: action.jobType.name,
            jobId: action.jobId,
            actionType: action.actionType,
            payload: jsonEncode(action.payload),
            mediaPath: Value(action.mediaPath),
            idempotencyKey: action.idempotencyKey,
            status: action.status.name,
            attempts: Value(action.attempts),
            nextAttemptAt: Value(action.nextAttemptAt?.millisecondsSinceEpoch),
            createdAt: action.createdAt.millisecondsSinceEpoch,
            lastFailure: Value(action.lastFailure),
          ),
        );
  }

  @override
  Future<OutboxAction?> nextDue({
    required String driverId,
    required DateTime now,
  }) async {
    final query = _database.select(_database.outboxRows)
      ..where(
        (row) =>
            row.driverId.equals(driverId) &
            row.status.equals(OutboxStatus.pending.name),
      )
      ..orderBy([(row) => OrderingTerm.asc(row.sequence)]);
    final rows = await query.get();

    final waitingJobs = <String>{};
    for (final row in rows) {
      final job = '${row.jobType}/${row.jobId}';
      if (waitingJobs.contains(job)) continue;

      final dueAt = row.nextAttemptAt;
      if (dueAt == null || dueAt <= now.millisecondsSinceEpoch) {
        return _toAction(row);
      }
      // An earlier action of this job is waiting for its retry: nothing later
      // on the same job may overtake it (T-OFF-02).
      waitingJobs.add(job);
    }
    return null;
  }

  @override
  Future<OutboxAction?> findById(String id) async {
    final row = await (_database.select(
      _database.outboxRows,
    )..where((row) => row.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toAction(row);
  }

  @override
  Future<int> pendingCount({required String driverId}) async {
    final count = _database.outboxRows.sequence.count();
    final query = _database.selectOnly(_database.outboxRows)
      ..addColumns([count])
      ..where(
        _database.outboxRows.driverId.equals(driverId) &
            _database.outboxRows.status.isIn([
              OutboxStatus.pending.name,
              OutboxStatus.sending.name,
            ]),
      );
    return (await query.getSingle()).read(count) ?? 0;
  }

  @override
  Future<List<OutboxAction>> rejectedActions({required String driverId}) async {
    final rows =
        await (_database.select(_database.outboxRows)..where(
              (row) =>
                  row.driverId.equals(driverId) &
                  row.status.equals(OutboxStatus.rejected.name),
            ))
            .get();
    return [for (final row in rows) _toAction(row)];
  }

  @override
  Future<bool> hasRejectedForJob({
    required String driverId,
    required OutboxJobType jobType,
    required String jobId,
  }) async {
    final query = _database.select(_database.outboxRows)
      ..where(
        (row) =>
            row.driverId.equals(driverId) &
            row.jobType.equals(jobType.name) &
            row.jobId.equals(jobId) &
            row.status.equals(OutboxStatus.rejected.name),
      )
      ..limit(1);
    return (await query.get()).isNotEmpty;
  }

  @override
  Future<void> markSending(String id) {
    return _updateStatus(id, OutboxStatus.sending);
  }

  @override
  Future<void> remove(String id) async {
    await (_database.delete(
      _database.outboxRows,
    )..where((row) => row.id.equals(id))).go();
  }

  @override
  Future<void> scheduleRetry({
    required String id,
    required int attempts,
    required DateTime nextAttemptAt,
    required String failureType,
  }) async {
    await (_database.update(
      _database.outboxRows,
    )..where((row) => row.id.equals(id))).write(
      OutboxRowsCompanion(
        status: Value(OutboxStatus.pending.name),
        attempts: Value(attempts),
        nextAttemptAt: Value(nextAttemptAt.millisecondsSinceEpoch),
        lastFailure: Value(failureType),
      ),
    );
  }

  @override
  Future<void> reject({
    required OutboxAction action,
    required String failureType,
  }) async {
    await _database.transaction(() async {
      await (_database.update(
        _database.outboxRows,
      )..where((row) => row.id.equals(action.id))).write(
        OutboxRowsCompanion(
          status: Value(OutboxStatus.rejected.name),
          lastFailure: Value(failureType),
        ),
      );
      await (_database.update(_database.outboxRows)..where(
            (row) =>
                row.driverId.equals(action.driverId) &
                row.jobType.equals(action.jobType.name) &
                row.jobId.equals(action.jobId) &
                row.sequence.isBiggerThanValue(action.sequence) &
                row.status.equals(OutboxStatus.pending.name),
          ))
          .write(
            OutboxRowsCompanion(
              status: Value(OutboxStatus.blocked.name),
            ),
          );
    });
  }

  @override
  Future<void> releaseToPending({required String id, String? failureType}) {
    return (_database.update(
      _database.outboxRows,
    )..where((row) => row.id.equals(id))).write(
      OutboxRowsCompanion(
        status: Value(OutboxStatus.pending.name),
        nextAttemptAt: const Value(null),
        lastFailure: Value(failureType),
      ),
    );
  }

  @override
  Future<void> recoverSending() {
    return (_database.update(_database.outboxRows)..where(
          (row) => row.status.equals(OutboxStatus.sending.name),
        ))
        .write(
          OutboxRowsCompanion(
            status: Value(OutboxStatus.pending.name),
          ),
        );
  }

  Future<void> _updateStatus(String id, OutboxStatus status) {
    return (_database.update(
      _database.outboxRows,
    )..where((row) => row.id.equals(id))).write(
      OutboxRowsCompanion(status: Value(status.name)),
    );
  }

  OutboxAction _toAction(OutboxRow row) {
    final decoded = jsonDecode(row.payload);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('An outbox payload must be a JSON object.');
    }
    return OutboxAction(
      id: row.id,
      sequence: row.sequence,
      driverId: row.driverId,
      jobType: OutboxJobType.values.byName(row.jobType),
      jobId: row.jobId,
      actionType: row.actionType,
      payload: decoded,
      idempotencyKey: row.idempotencyKey,
      status: OutboxStatus.values.byName(row.status),
      attempts: row.attempts,
      nextAttemptAt: row.nextAttemptAt == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(
              row.nextAttemptAt!,
              isUtc: true,
            ),
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        row.createdAt,
        isUtc: true,
      ),
      mediaPath: row.mediaPath,
      lastFailure: row.lastFailure,
    );
  }
}
