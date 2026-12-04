import 'dart:io';

import 'package:cobrago_driver/core/sync/drift/drift_outbox_store.dart';
import 'package:cobrago_driver/core/sync/drift/outbox_database.dart';
import 'package:cobrago_driver/core/sync/outbox_action.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

OutboxAction _action({
  required String id,
  String driverId = 'driver-1',
  OutboxJobType jobType = OutboxJobType.ride,
  String jobId = 'job-1',
  String actionType = 'ride.advance',
  Map<String, Object?> payload = const {'status': 'arrived'},
  String idempotencyKey = 'key-1',
  OutboxStatus status = OutboxStatus.pending,
  int attempts = 0,
  DateTime? nextAttemptAt,
  DateTime? createdAt,
  String? mediaPath,
  String? lastFailure,
}) {
  return OutboxAction(
    id: id,
    sequence: 0,
    driverId: driverId,
    jobType: jobType,
    jobId: jobId,
    actionType: actionType,
    payload: payload,
    idempotencyKey: idempotencyKey,
    status: status,
    attempts: attempts,
    nextAttemptAt: nextAttemptAt,
    createdAt: createdAt ?? DateTime.utc(2026, 12, 3, 12),
    mediaPath: mediaPath,
    lastFailure: lastFailure,
  );
}

void main() {
  late OutboxDatabase database;
  late DriftOutboxStore store;

  setUp(() async {
    database = OutboxDatabase.inMemory();
    store = await DriftOutboxStore.open(database);
  });

  tearDown(() => database.close());

  test('an action survives closing and reopening the file database', () async {
    final directory = await Directory.systemTemp.createTemp('outbox-test');
    addTearDown(() => directory.delete(recursive: true));
    final file = File(
      '${directory.path}${Platform.pathSeparator}outbox.sqlite',
    );

    final first = OutboxDatabase(NativeDatabase(file));
    final firstStore = await DriftOutboxStore.open(first);
    await firstStore.insert(_action(id: 'a1'));
    await first.close();

    final second = OutboxDatabase(NativeDatabase(file));
    final secondStore = await DriftOutboxStore.open(second);
    addTearDown(second.close);

    final restored = await secondStore.findById('a1');
    expect(restored, isNotNull);
    expect(restored!.payload, {'status': 'arrived'});
    expect(restored.idempotencyKey, 'key-1');
  });

  test('a row left sending by a crash is pending again when the database '
      'opens', () async {
    final directory = await Directory.systemTemp.createTemp('outbox-test');
    addTearDown(() => directory.delete(recursive: true));
    final file = File(
      '${directory.path}${Platform.pathSeparator}outbox.sqlite',
    );

    final first = OutboxDatabase(NativeDatabase(file));
    final firstStore = await DriftOutboxStore.open(first);
    await firstStore.insert(_action(id: 'a1'));
    await firstStore.markSending('a1');
    await first.close();

    final second = OutboxDatabase(NativeDatabase(file));
    final secondStore = await DriftOutboxStore.open(second);
    addTearDown(second.close);

    final restored = await secondStore.findById('a1');
    expect(restored!.status, OutboxStatus.pending);
    expect(restored.attempts, 0);
  });

  test(
    'the next due action is the oldest pending one across two jobs',
    () async {
      await store.insert(_action(id: 'a1'));
      await store.insert(_action(id: 'b1', jobId: 'job-2'));
      await store.insert(_action(id: 'a2'));

      final now = DateTime.utc(2026, 12, 3, 12);

      expect((await store.nextDue(driverId: 'driver-1', now: now))!.id, 'a1');
      await store.remove('a1');
      expect((await store.nextDue(driverId: 'driver-1', now: now))!.id, 'b1');
      await store.remove('b1');
      expect((await store.nextDue(driverId: 'driver-1', now: now))!.id, 'a2');
    },
  );

  test('an action scheduled for later is not offered before its time, and a '
      'later sibling never overtakes it', () async {
    final now = DateTime.utc(2026, 12, 3, 12);
    await store.insert(
      _action(id: 'a1', nextAttemptAt: now.add(const Duration(seconds: 5))),
    );
    await store.insert(_action(id: 'a2'));

    expect(await store.nextDue(driverId: 'driver-1', now: now), isNull);

    final later = now.add(const Duration(seconds: 5));
    expect((await store.nextDue(driverId: 'driver-1', now: later))!.id, 'a1');
  });

  test(
    'rejecting an action blocks its later siblings on the same job only',
    () async {
      await store.insert(_action(id: 'a1'));
      await store.insert(_action(id: 'a2'));
      await store.insert(_action(id: 'b1', jobId: 'job-2'));
      final rejected = (await store.findById('a1'))!;

      await store.reject(action: rejected, failureType: 'NotFoundFailure');

      expect((await store.findById('a1'))!.status, OutboxStatus.rejected);
      expect((await store.findById('a2'))!.status, OutboxStatus.blocked);
      expect((await store.findById('b1'))!.status, OutboxStatus.pending);
      expect(
        (await store.nextDue(
          driverId: 'driver-1',
          now: DateTime.utc(2026, 12, 3, 12),
        ))!.id,
        'b1',
      );
    },
  );

  test(
    'a retry changes bookkeeping only, never the payload or the key',
    () async {
      await store.insert(
        _action(id: 'a1', payload: const {'status': 'arrived', 'count': 2}),
      );
      final next = DateTime.utc(2026, 12, 3, 12, 30);

      await store.scheduleRetry(
        id: 'a1',
        attempts: 3,
        nextAttemptAt: next,
        failureType: 'ServerFailure',
      );

      final row = (await store.findById('a1'))!;
      expect(row.status, OutboxStatus.pending);
      expect(row.attempts, 3);
      expect(row.nextAttemptAt, next);
      expect(row.lastFailure, 'ServerFailure');
      expect(row.payload, {'status': 'arrived', 'count': 2});
      expect(row.idempotencyKey, 'key-1');
    },
  );

  test(
    "another driver's actions are never offered, counted or deleted",
    () async {
      await store.insert(_action(id: 'a1'));
      await store.insert(_action(id: 'b1', driverId: 'driver-2'));

      final due = await store.nextDue(
        driverId: 'driver-1',
        now: DateTime.utc(2026, 12, 3, 12),
      );

      expect(due!.id, 'a1');
      expect(await store.pendingCount(driverId: 'driver-1'), 1);
      expect(await store.pendingCount(driverId: 'driver-2'), 1);
      expect(await store.rejectedActions(driverId: 'driver-1'), isEmpty);
    },
  );

  test('the pending count covers pending and sending rows only', () async {
    await store.insert(_action(id: 'pending'));
    await store.insert(_action(id: 'sending', jobId: 'job-2'));
    await store.markSending('sending');
    await store.insert(_action(id: 'rejected', jobId: 'job-3'));
    await store.reject(
      action: (await store.findById('rejected'))!,
      failureType: 'NotFoundFailure',
    );
    await store.insert(_action(id: 'blocker', jobId: 'job-4'));
    await store.insert(_action(id: 'blocked', jobId: 'job-4'));
    await store.reject(
      action: (await store.findById('blocker'))!,
      failureType: 'NotFoundFailure',
    );

    expect((await store.findById('blocked'))!.status, OutboxStatus.blocked);
    expect(await store.pendingCount(driverId: 'driver-1'), 2);
  });

  test(
    'the rejected list carries the failure type and no server text',
    () async {
      await store.insert(_action(id: 'a1'));
      await store.reject(
        action: (await store.findById('a1'))!,
        failureType: 'ValidationFailure',
      );

      final rejected = await store.rejectedActions(driverId: 'driver-1');

      expect(rejected, hasLength(1));
      expect(rejected.single.lastFailure, 'ValidationFailure');
      expect(rejected.single.status, OutboxStatus.rejected);
    },
  );
}
