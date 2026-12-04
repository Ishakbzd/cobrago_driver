import 'package:cobrago_driver/core/sync/id_generator.dart';
import 'package:cobrago_driver/core/sync/outbox_action.dart';
import 'package:cobrago_driver/core/sync/outbox_action_registry.dart';
import 'package:cobrago_driver/core/sync/outbox_event.dart';
import 'package:cobrago_driver/core/sync/outbox_store.dart';
import 'package:cobrago_driver/core/sync/outbox_worker.dart';
import 'package:cobrago_driver/core/time/clock.dart';

/// The only way a feature adds work (sections 3 and 5).
class Outbox {
  Outbox({
    required OutboxStore store,
    required OutboxActionRegistry registry,
    required IdGenerator idGenerator,
    required OutboxWorker worker,
    required Clock clock,
  }) : _store = store,
       _registry = registry,
       _idGenerator = idGenerator,
       _worker = worker,
       _clock = clock;

  final OutboxStore _store;
  final OutboxActionRegistry _registry;
  final IdGenerator _idGenerator;
  final OutboxWorker _worker;
  final Clock _clock;

  Stream<OutboxEvent> get events => _worker.events;

  Future<int> pendingCount(String driverId) {
    return _store.pendingCount(driverId: driverId);
  }

  Future<List<OutboxAction>> rejectedActions(String driverId) {
    return _store.rejectedActions(driverId: driverId);
  }

  /// Creates the id and the Idempotency-Key once, freezes the payload, refuses
  /// an unregistered action type and wakes the worker.
  Future<OutboxAction> enqueue(OutboxDraft draft) async {
    _registry.handlerFor(draft.actionType);
    final blocked = await _store.hasRejectedForJob(
      driverId: draft.driverId,
      jobType: draft.jobType,
      jobId: draft.jobId,
    );
    final action = OutboxAction(
      id: _idGenerator.newId(),
      sequence: 0,
      driverId: draft.driverId,
      jobType: draft.jobType,
      jobId: draft.jobId,
      actionType: draft.actionType,
      payload: draft.payload,
      mediaPath: draft.mediaPath,
      idempotencyKey: _idGenerator.newKey(),
      status: blocked ? OutboxStatus.blocked : OutboxStatus.pending,
      createdAt: _clock.now(),
    );
    await _store.insert(action);
    await _worker.wake();
    return action;
  }
}
