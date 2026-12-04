import 'dart:async';

import 'package:cobrago_driver/core/error/failure.dart';
import 'package:cobrago_driver/core/error/result.dart';
import 'package:cobrago_driver/core/logging/app_logger.dart';
import 'package:cobrago_driver/core/sync/media_files.dart';
import 'package:cobrago_driver/core/sync/outbox_action.dart';
import 'package:cobrago_driver/core/sync/outbox_action_registry.dart';
import 'package:cobrago_driver/core/sync/outbox_event.dart';
import 'package:cobrago_driver/core/sync/outbox_failure_policy.dart';
import 'package:cobrago_driver/core/sync/outbox_retry_policy.dart';
import 'package:cobrago_driver/core/sync/outbox_store.dart';
import 'package:cobrago_driver/core/sync/outbox_ticker.dart';
import 'package:cobrago_driver/core/time/clock.dart';

/// Sends queued actions: one in flight, oldest due first, never overtaking an
/// earlier action of the same job (`OFFLINE_AND_SYNC.md` sections 5 to 7).
class OutboxWorker {
  OutboxWorker({
    required OutboxStore store,
    required OutboxActionRegistry registry,
    required OutboxFailurePolicy failurePolicy,
    required OutboxRetryPolicy retryPolicy,
    required MediaFiles media,
    required Clock clock,
    required AppLogger logger,
    required OutboxTickSource ticker,
  }) : _store = store,
       _registry = registry,
       _failurePolicy = failurePolicy,
       _retryPolicy = retryPolicy,
       _media = media,
       _clock = clock,
       _logger = logger,
       _ticker = ticker;

  final OutboxStore _store;
  final OutboxActionRegistry _registry;
  final OutboxFailurePolicy _failurePolicy;
  final OutboxRetryPolicy _retryPolicy;
  final MediaFiles _media;
  final Clock _clock;
  final AppLogger _logger;
  final OutboxTickSource _ticker;
  final StreamController<OutboxEvent> _events =
      StreamController<OutboxEvent>.broadcast();

  StreamSubscription<void>? _ticks;
  String? _driverId;
  bool _paused = false;
  Future<void>? _activeDrain;

  /// Announced to subscribers (the active-job refresh, I-24, and later the
  /// rejected-action screen).
  Stream<OutboxEvent> get events => _events.stream;

  bool get isPaused => _paused;

  /// Begins a session: sends at once, then on every tick. Call only after the
  /// driver is signed in (Q-012 keeps this out of production until T-07).
  Future<void> start(String driverId) async {
    _stopTicking();
    _driverId = driverId;
    _paused = false;
    _ticker.start();
    _ticks = _ticker.ticks.listen((_) => unawaited(drain()));
    await drain();
  }

  void stop() {
    _stopTicking();
    _driverId = null;
    _paused = false;
  }

  /// Drains on demand: an enqueue wakes the worker at once.
  Future<void> wake() async {
    if (_driverId == null || _paused) return;
    await drain();
  }

  /// Sends every due action for the started driver. Concurrent calls share the
  /// same run, so only one request is ever in flight.
  Future<void> drain() {
    return _activeDrain ??= _drainLoop().whenComplete(
      () => _activeDrain = null,
    );
  }

  Future<void> _drainLoop() async {
    while (true) {
      final driverId = _driverId;
      if (driverId == null || _paused) return;

      final action = await _store.nextDue(
        driverId: driverId,
        now: _clock.now(),
      );
      if (action == null) return;

      await _store.markSending(action.id);
      final handler = _registry.handlerFor(action.actionType);
      final result = await _send(handler, action);

      switch (result) {
        case Success<void>():
          await _store.remove(action.id);
          await _deleteMedia(action);
          _events.add(OutboxActionApplied(action));
        case Failure<void>(:final failure):
          await _handleFailure(handler, action, failure);
      }
    }
  }

  Future<Result<void>> _send(
    OutboxActionHandler handler,
    OutboxAction action,
  ) async {
    try {
      return await handler.send(action);
    } on Exception catch (error, stackTrace) {
      _logger.error(
        'Outbox send threw for ${action.actionType}.',
        error,
        stackTrace,
      );
      return const Failure<void>(UnknownFailure());
    }
  }

  Future<void> _handleFailure(
    OutboxActionHandler handler,
    OutboxAction action,
    AppFailure failure,
  ) async {
    final alreadyApplied =
        failure is InvalidStateFailure && await handler.alreadyApplied(action);
    final decision = _failurePolicy.decide(
      failure,
      alreadyApplied: alreadyApplied,
    );
    final failureType = failure.runtimeType.toString();

    switch (decision.action) {
      case OutboxFailureAction.retry:
        if (decision.logDefect) _logDefect(action, failureType);
        final attempts = action.attempts + 1;
        await _store.scheduleRetry(
          id: action.id,
          attempts: attempts,
          nextAttemptAt: _clock.now().add(_retryPolicy.delayFor(attempts)),
          failureType: failureType,
        );
      case OutboxFailureAction.reject:
      case OutboxFailureAction.pauseAndReject:
        if (decision.logDefect) _logDefect(action, failureType);
        await _store.reject(action: action, failureType: failureType);
        _events.add(
          OutboxActionRejected(action, failureType: failureType),
        );
        if (decision.action == OutboxFailureAction.pauseAndReject) {
          _paused = true;
        }
      case OutboxFailureAction.supersede:
        await _store.remove(action.id);
        await _deleteMedia(action);
      case OutboxFailureAction.pauseAndKeep:
        await _store.releaseToPending(
          id: action.id,
          failureType: failureType,
        );
        _paused = true;
    }
  }

  void _logDefect(OutboxAction action, String failureType) {
    _logger.error(
      'Outbox defect: $failureType for ${action.actionType}; the action is '
      'never dropped.',
    );
  }

  Future<void> _deleteMedia(OutboxAction action) async {
    final path = action.mediaPath;
    if (path == null) return;
    try {
      await _media.delete(path);
    } on Exception catch (error, stackTrace) {
      _logger.warn(
        'The outbox could not delete a media file.',
        error,
        stackTrace,
      );
    }
  }

  void _stopTicking() {
    unawaited(_ticks?.cancel());
    _ticks = null;
    _ticker.stop();
  }
}
