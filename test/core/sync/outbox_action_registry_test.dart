import 'package:cobrago_driver/core/error/result.dart';
import 'package:cobrago_driver/core/sync/outbox_action_registry.dart';
import 'package:flutter_test/flutter_test.dart';

OutboxActionHandler _handler(String actionType) {
  return OutboxActionHandler(
    actionType: actionType,
    send: (_) async => const Success<void>(null),
  );
}

void main() {
  test('a second handler for the same action type is refused', () {
    final registry = OutboxActionRegistry()..register(_handler('ride.advance'));

    expect(
      () => registry.register(_handler('ride.advance')),
      throwsA(isA<StateError>()),
    );
    expect(
      registry.handlerFor('ride.advance').actionType,
      'ride.advance',
    );
  });

  test('an action type without a handler is refused', () {
    final registry = OutboxActionRegistry();

    expect(
      () => registry.handlerFor('ride.advance'),
      throwsA(isA<StateError>()),
    );
    expect(registry.handlers, isEmpty);
  });
}
