import 'package:equatable/equatable.dart';

/// An amount of money in integer cents.
///
/// Never a floating point value (T-MONEY-01). The currency is CAD; the
/// server states amounts as `{cents, currency}` (I-17).
class Money extends Equatable {
  const Money({required this.cents, this.currency = 'CAD'});

  final int cents;
  final String currency;

  @override
  List<Object?> get props => [cents, currency];
}
