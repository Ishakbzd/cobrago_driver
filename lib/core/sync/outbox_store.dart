import 'package:cobrago_driver/core/sync/outbox_action.dart';

/// The store the worker and the facade use. Implemented by drift in
/// `drift/drift_outbox_store.dart`.
abstract interface class OutboxStore {
  /// Persists a row. The database assigns [OutboxAction.sequence].
  Future<void> insert(OutboxAction action);

  /// The oldest due `pending` row for [driverId], never overtaking an earlier
  /// action of the same job that is waiting for its retry.
  Future<OutboxAction?> nextDue({
    required String driverId,
    required DateTime now,
  });

  Future<OutboxAction?> findById(String id);

  /// `pending` and `sending` rows only, for the pending indicator.
  Future<int> pendingCount({required String driverId});

  /// The rejected rows, with the failure type and no server text.
  Future<List<OutboxAction>> rejectedActions({required String driverId});

  /// True when any action of the job was rejected, so a new action of that job
  /// starts blocked (T-OFF-04).
  Future<bool> hasRejectedForJob({
    required String driverId,
    required OutboxJobType jobType,
    required String jobId,
  });

  Future<void> markSending(String id);

  /// Removes a row after a confirmed send, a supersede or a discard.
  Future<void> remove(String id);

  Future<void> scheduleRetry({
    required String id,
    required int attempts,
    required DateTime nextAttemptAt,
    required String failureType,
  });

  /// Marks [action] rejected and blocks its later siblings on the same job.
  Future<void> reject({
    required OutboxAction action,
    required String failureType,
  });

  /// Returns a row to `pending` without counting an attempt (401 pause).
  Future<void> releaseToPending({required String id, String? failureType});

  /// A crash while sending leaves a row `sending`; on open it is pending again.
  Future<void> recoverSending();
}
