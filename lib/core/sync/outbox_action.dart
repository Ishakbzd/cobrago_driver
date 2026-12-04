import 'package:equatable/equatable.dart';

/// Ride or delivery: the unit an action belongs to (one active job, I-24).
enum OutboxJobType { ride, delivery }

/// `OFFLINE_AND_SYNC.md` section 4. `done` and `superseded` remove the row.
enum OutboxStatus { pending, sending, rejected, blocked }

/// One persisted action, exactly as the worker sees it.
class OutboxAction extends Equatable {
  const OutboxAction({
    required this.id,
    required this.sequence,
    required this.driverId,
    required this.jobType,
    required this.jobId,
    required this.actionType,
    required this.payload,
    required this.idempotencyKey,
    required this.status,
    required this.createdAt,
    this.mediaPath,
    this.attempts = 0,
    this.nextAttemptAt,
    this.lastFailure,
  });

  final String id;

  /// FIFO order, assigned by the database.
  final int sequence;

  final String driverId;
  final OutboxJobType jobType;
  final String jobId;

  /// Owned by the producing feature, for example `ride.advance`.
  final String actionType;

  /// Frozen at enqueue time; a retry sends exactly this body.
  final Map<String, Object?> payload;

  final String? mediaPath;

  /// Created once per user action and reused by every retry (I-22).
  final String idempotencyKey;

  final OutboxStatus status;
  final int attempts;
  final DateTime? nextAttemptAt;
  final DateTime createdAt;

  /// The failure type name only; never the backend `message`.
  final String? lastFailure;

  @override
  List<Object?> get props => [
    id,
    sequence,
    driverId,
    jobType,
    jobId,
    actionType,
    idempotencyKey,
    status,
    attempts,
    nextAttemptAt,
    createdAt,
    mediaPath,
    lastFailure,
  ];
}

/// What a feature hands to the outbox. The id, key and frozen payload are
/// created by `Outbox.enqueue`, never by the caller.
class OutboxDraft {
  OutboxDraft({
    required this.driverId,
    required this.jobType,
    required this.jobId,
    required this.actionType,
    required Map<String, Object?> payload,
    this.mediaPath,
  }) : payload = Map.unmodifiable(payload);

  final String driverId;
  final OutboxJobType jobType;
  final String jobId;
  final String actionType;
  final Map<String, Object?> payload;
  final String? mediaPath;
}
