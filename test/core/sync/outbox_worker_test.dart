import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:cobrago_driver/core/error/failure.dart';
import 'package:cobrago_driver/core/error/result.dart';
import 'package:cobrago_driver/core/logging/app_logger.dart';
import 'package:cobrago_driver/core/sync/drift/drift_outbox_store.dart';
import 'package:cobrago_driver/core/sync/drift/outbox_database.dart';
import 'package:cobrago_driver/core/sync/media_files.dart';
import 'package:cobrago_driver/core/sync/outbox_action.dart';
import 'package:cobrago_driver/core/sync/outbox_action_registry.dart';
import 'package:cobrago_driver/core/sync/outbox_event.dart';
import 'package:cobrago_driver/core/sync/outbox_failure_policy.dart';
import 'package:cobrago_driver/core/sync/outbox_retry_policy.dart';
import 'package:cobrago_driver/core/sync/outbox_ticker.dart';
import 'package:cobrago_driver/core/sync/outbox_worker.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/capturing_log_output.dart';
import '../../helpers/fake_clock.dart';

class _FakeTickSource implements OutboxTickSource {
  final StreamController<void> _controller = StreamController<void>.broadcast();
  bool started = false;

  @override
  Stream<void> get ticks => _controller.stream;

  @override
  void start() => started = true;

  @override
  void stop() => started = false;

  void push() => _controller.add(null);

  Future<void> close() => _controller.close();
}

/// Jitter is neutral at 0.5, so the scheduled delay is exact.
class _JitterlessRandom implements Random {
  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0.5;

  @override
  int nextInt(int max) => 0;
}

class _Harness {
  _Harness({
    required this.send,
    this.alreadyApplied,
  });

  final Future<Result<void>> Function(OutboxAction) send;
  final Future<bool> Function(OutboxAction)? alreadyApplied;
  final ticker = _FakeTickSource();
  final clock = FakeClock(DateTime.utc(2026, 12, 3, 12));
  final loggerOutput = CapturingLogOutput();
  final events = <OutboxEvent>[];
  final sent = <OutboxAction>[];
  late final OutboxDatabase database;
  late final DriftOutboxStore store;
  late OutboxWorker worker;

  Future<void> init() async {
    database = OutboxDatabase.inMemory();
    store = await DriftOutboxStore.open(database);
    worker = OutboxWorker(
      store: store,
      registry: OutboxActionRegistry([
        OutboxActionHandler(
          actionType: 'ride.advance',
          send: (action) {
            sent.add(action);
            return send(action);
          },
          alreadyApplied: alreadyApplied ?? ((_) async => false),
        ),
      ]),
      failurePolicy: const OutboxFailurePolicy(),
      retryPolicy: OutboxRetryPolicy(random: _JitterlessRandom()),
      media: const LocalMediaFiles(),
      clock: clock,
      logger: AppLogger(
        name: 'test',
        level: AppLogLevel.debug,
        output: loggerOutput,
      ),
      ticker: ticker,
    );
    worker.events.listen(events.add);
  }

  Future<void> dispose() async {
    worker.stop();
    await database.close();
    await ticker.close();
  }
}

OutboxAction _action({
  required String id,
  String jobId = 'job-1',
  String? mediaPath,
  DateTime? nextAttemptAt,
}) {
  return OutboxAction(
    id: id,
    sequence: 0,
    driverId: 'driver-1',
    jobType: OutboxJobType.ride,
    jobId: jobId,
    actionType: 'ride.advance',
    payload: const {'status': 'arrived'},
    idempotencyKey: 'key-$id',
    status: OutboxStatus.pending,
    nextAttemptAt: nextAttemptAt,
    createdAt: DateTime.utc(2026, 12, 3, 12),
    mediaPath: mediaPath,
  );
}

void main() {
  test('a due action is sent once, removed and announced', () async {
    final harness = _Harness(send: (_) async => const Success<void>(null));
    await harness.init();
    addTearDown(harness.dispose);
    await harness.store.insert(_action(id: 'a1'));

    await harness.worker.start('driver-1');
    await pumpEventQueue();

    expect(harness.sent, hasLength(1));
    expect(harness.sent.single.id, 'a1');
    expect(await harness.store.findById('a1'), isNull);
    expect(harness.events.single, isA<OutboxActionApplied>());
  });

  test('a retried action reuses its original key and body', () async {
    var attempts = 0;
    final harness = _Harness(
      send: (_) async {
        attempts++;
        return attempts == 1
            ? const Failure<void>(NetworkFailure())
            : const Success<void>(null);
      },
    );
    await harness.init();
    addTearDown(harness.dispose);
    await harness.store.insert(_action(id: 'a1'));

    await harness.worker.start('driver-1');
    final waiting = (await harness.store.findById('a1'))!;
    expect(waiting.status, OutboxStatus.pending);
    expect(waiting.attempts, 1);

    harness.clock.advance(const Duration(seconds: 3));
    await harness.worker.wake();

    expect(harness.sent, hasLength(2));
    expect(harness.sent[1].idempotencyKey, harness.sent[0].idempotencyKey);
    expect(harness.sent[1].payload, harness.sent[0].payload);
    expect(await harness.store.findById('a1'), isNull);
  });

  test('the next attempt waits for the scheduled delay', () async {
    final harness = _Harness(
      send: (_) async => const Failure<void>(ServerFailure()),
    );
    await harness.init();
    addTearDown(harness.dispose);
    await harness.store.insert(_action(id: 'a1'));

    await harness.worker.start('driver-1');
    await harness.worker.wake();

    expect(harness.sent, hasLength(1));
    expect(
      await harness.store.nextDue(
        driverId: 'driver-1',
        now: harness.clock.now(),
      ),
      isNull,
    );

    harness.clock.advance(const Duration(seconds: 3));
    await harness.worker.wake();
    expect(harness.sent, hasLength(2));
  });

  test('a rejected action blocks its later siblings and is announced to the '
      'driver', () async {
    final harness = _Harness(
      send: (_) async => const Failure<void>(NotFoundFailure()),
    );
    await harness.init();
    addTearDown(harness.dispose);
    await harness.store.insert(_action(id: 'a1'));
    await harness.store.insert(_action(id: 'a2'));

    await harness.worker.start('driver-1');
    await pumpEventQueue();

    expect(harness.sent, hasLength(1));
    expect((await harness.store.findById('a1'))!.status, OutboxStatus.rejected);
    expect((await harness.store.findById('a2'))!.status, OutboxStatus.blocked);
    final event = harness.events.single;
    expect(event, isA<OutboxActionRejected>());
    expect((event as OutboxActionRejected).failureType, 'NotFoundFailure');
  });

  test('a superseded action is removed without an announcement', () async {
    final harness = _Harness(
      send: (_) async => const Failure<void>(InvalidStateFailure()),
      alreadyApplied: (_) async => true,
    );
    await harness.init();
    addTearDown(harness.dispose);
    await harness.store.insert(_action(id: 'a1'));

    await harness.worker.start('driver-1');
    await pumpEventQueue();

    expect(await harness.store.findById('a1'), isNull);
    expect(harness.events, isEmpty);
  });

  test('an idempotency mismatch is logged as a defect and rejected', () async {
    final harness = _Harness(
      send: (_) async => const Failure<void>(IdempotencyMismatchFailure()),
    );
    await harness.init();
    addTearDown(harness.dispose);
    await harness.store.insert(_action(id: 'a1'));

    await harness.worker.start('driver-1');
    await pumpEventQueue();

    expect((await harness.store.findById('a1'))!.status, OutboxStatus.rejected);
    expect(
      harness.loggerOutput.lines,
      anyElement(contains('Outbox defect')),
    );
  });

  test(
    'a 401 pauses every row, and a new session drains the preserved rows',
    () async {
      var rejectAll = true;
      final harness = _Harness(
        send: (_) async => rejectAll
            ? const Failure<void>(UnauthenticatedFailure())
            : const Success<void>(null),
      );
      await harness.init();
      addTearDown(harness.dispose);
      await harness.store.insert(_action(id: 'a1'));
      await harness.store.insert(_action(id: 'a2', jobId: 'job-2'));

      await harness.worker.start('driver-1');
      await pumpEventQueue();

      expect(harness.worker.isPaused, isTrue);
      expect(harness.sent, hasLength(1));
      expect(await harness.store.pendingCount(driverId: 'driver-1'), 2);
      expect(harness.events, isEmpty);

      rejectAll = false;
      await harness.worker.start('driver-1');
      await pumpEventQueue();

      expect(harness.sent, hasLength(3));
      expect(await harness.store.pendingCount(driverId: 'driver-1'), 0);
      expect(harness.events, hasLength(2));
    },
  );

  test(
    'only one send is in flight even when a drain is asked for twice',
    () async {
      final harness = _Harness(
        send: (_) async {
          await Future<void>.delayed(Duration.zero);
          return const Success<void>(null);
        },
      );
      await harness.init();
      addTearDown(harness.dispose);
      await harness.store.insert(_action(id: 'a1'));
      await harness.store.insert(_action(id: 'a2', jobId: 'job-2'));

      await Future.wait([
        harness.worker.start('driver-1'),
        harness.worker.wake(),
      ]);

      expect(harness.sent, hasLength(2));
      expect(harness.sent.map((action) => action.id).toSet(), {'a1', 'a2'});
    },
  );

  test(
    'a successful send deletes the photo and a rejection keeps it',
    () async {
      final directory = await Directory.systemTemp.createTemp('outbox-photo');
      addTearDown(() => directory.delete(recursive: true));
      final sentPhoto = File('${directory.path}/sent.jpg')
        ..writeAsBytesSync([1, 2, 3]);
      final keptPhoto = File('${directory.path}/kept.jpg')
        ..writeAsBytesSync([4, 5, 6]);

      final harness = _Harness(
        send: (action) async => action.id == 'a2'
            ? const Failure<void>(NotFoundFailure())
            : const Success<void>(null),
      );
      await harness.init();
      addTearDown(harness.dispose);
      await harness.store.insert(_action(id: 'a1', mediaPath: sentPhoto.path));
      await harness.store.insert(
        _action(id: 'a2', jobId: 'job-2', mediaPath: keptPhoto.path),
      );

      await harness.worker.start('driver-1');
      await pumpEventQueue();

      expect(sentPhoto.existsSync(), isFalse);
      expect(keptPhoto.existsSync(), isTrue);
    },
  );

  test('starting a session sends at once and then on every tick', () async {
    final harness = _Harness(send: (_) async => const Success<void>(null));
    await harness.init();
    addTearDown(harness.dispose);
    await harness.store.insert(_action(id: 'a1'));

    await harness.worker.start('driver-1');
    expect(harness.sent, hasLength(1));
    expect(harness.ticker.started, isTrue);

    await harness.store.insert(_action(id: 'a2', jobId: 'job-2'));
    harness.ticker.push();
    await pumpEventQueue();

    expect(harness.sent, hasLength(2));
  });

  test('stopping the session sends nothing more', () async {
    final harness = _Harness(send: (_) async => const Success<void>(null));
    await harness.init();
    addTearDown(harness.dispose);
    await harness.store.insert(_action(id: 'a1'));

    await harness.worker.start('driver-1');
    harness.worker.stop();
    await harness.store.insert(_action(id: 'a2', jobId: 'job-2'));
    harness.ticker.push();
    await pumpEventQueue();

    expect(harness.sent, hasLength(1));
    expect(harness.ticker.started, isFalse);
  });

  test('a row that is not due is skipped without a handler call', () async {
    final harness = _Harness(send: (_) async => const Success<void>(null));
    await harness.init();
    addTearDown(harness.dispose);
    await harness.store.insert(
      _action(
        id: 'a1',
        nextAttemptAt: DateTime.utc(2026, 12, 3, 12, 1),
      ),
    );

    await harness.worker.start('driver-1');

    expect(harness.sent, isEmpty);
  });
}
