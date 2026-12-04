import 'package:cobrago_driver/core/error/result.dart';
import 'package:cobrago_driver/core/sync/id_generator.dart';
import 'package:cobrago_driver/core/sync/outbox.dart';
import 'package:cobrago_driver/core/sync/outbox_action.dart';
import 'package:cobrago_driver/core/sync/outbox_action_registry.dart';
import 'package:cobrago_driver/core/sync/outbox_store.dart';
import 'package:cobrago_driver/core/sync/outbox_worker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fake_clock.dart';

class MockOutboxStore extends Mock implements OutboxStore {}

class MockOutboxWorker extends Mock implements OutboxWorker {}

class _FixedIds implements IdGenerator {
  int _next = 0;

  @override
  String newId() => 'id-${++_next}';

  @override
  String newKey() => 'key-$_next';
}

OutboxAction _fallbackAction() {
  return OutboxAction(
    id: 'fallback',
    sequence: 0,
    driverId: 'driver-1',
    jobType: OutboxJobType.ride,
    jobId: 'job-1',
    actionType: 'ride.advance',
    payload: const {},
    idempotencyKey: 'fallback-key',
    status: OutboxStatus.pending,
    createdAt: DateTime.utc(2026, 12, 3, 12),
  );
}

void main() {
  late MockOutboxStore store;
  late MockOutboxWorker worker;
  late FakeClock clock;

  setUpAll(() {
    registerFallbackValue(_fallbackAction());
    registerFallbackValue(OutboxJobType.ride);
  });

  setUp(() {
    store = MockOutboxStore();
    worker = MockOutboxWorker();
    clock = FakeClock(DateTime.utc(2026, 12, 3, 12));
    when(() => store.insert(any())).thenAnswer((_) async {});
    when(
      () => store.hasRejectedForJob(
        driverId: any(named: 'driverId'),
        jobType: any(named: 'jobType'),
        jobId: any(named: 'jobId'),
      ),
    ).thenAnswer((_) async => false);
    when(() => worker.wake()).thenAnswer((_) async {});
  });

  Outbox build({bool withHandler = true}) {
    final registry = OutboxActionRegistry(
      withHandler
          ? [
              OutboxActionHandler(
                actionType: 'ride.advance',
                send: (_) async => const Success<void>(null),
              ),
            ]
          : const [],
    );
    return Outbox(
      store: store,
      registry: registry,
      idGenerator: _FixedIds(),
      worker: worker,
      clock: clock,
    );
  }

  OutboxDraft draft({Map<String, Object?>? payload}) {
    return OutboxDraft(
      driverId: 'driver-1',
      jobType: OutboxJobType.ride,
      jobId: 'job-1',
      actionType: 'ride.advance',
      payload: payload ?? {'status': 'arrived'},
    );
  }

  test('enqueuing stores one pending action with an id, a key and the frozen '
      'payload', () async {
    final payload = <String, Object?>{'status': 'arrived'};

    await build().enqueue(draft(payload: payload));

    final action =
        verify(() => store.insert(captureAny())).captured.single
            as OutboxAction;
    expect(action.id, 'id-1');
    expect(action.idempotencyKey, 'key-1');
    expect(action.status, OutboxStatus.pending);
    expect(action.attempts, 0);
    expect(action.payload, {'status': 'arrived'});
    expect(action.createdAt, clock.now());

    payload['status'] = 'done';
    expect(action.payload, {'status': 'arrived'});
  });

  test('enqueuing refuses an action type with no registered handler', () async {
    await expectLater(
      build(withHandler: false).enqueue(draft()),
      throwsA(isA<StateError>()),
    );

    verifyNever(() => store.insert(any()));
  });

  test(
    'enqueuing for a job that already has a rejected action starts blocked',
    () async {
      when(
        () => store.hasRejectedForJob(
          driverId: any(named: 'driverId'),
          jobType: any(named: 'jobType'),
          jobId: any(named: 'jobId'),
        ),
      ).thenAnswer((_) async => true);

      await build().enqueue(draft());

      final action =
          verify(() => store.insert(captureAny())).captured.single
              as OutboxAction;
      expect(action.status, OutboxStatus.blocked);
    },
  );

  test('enqueuing wakes the worker at once', () async {
    await build().enqueue(draft());

    verify(() => worker.wake()).called(1);
  });
}
