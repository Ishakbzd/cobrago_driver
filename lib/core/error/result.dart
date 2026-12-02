import 'package:cobrago_driver/core/error/failure.dart';
import 'package:equatable/equatable.dart';

/// The outcome of a use case: a value, or a domain failure.
///
/// A Bloc switches on the case; no layer above the repository throws.
sealed class Result<T> extends Equatable {
  const Result();
}

final class Success<T> extends Result<T> {
  const Success(this.value);

  final T value;

  @override
  List<Object?> get props => [value];
}

final class Failure<T> extends Result<T> {
  const Failure(this.failure);

  final AppFailure failure;

  @override
  List<Object?> get props => [failure];
}
