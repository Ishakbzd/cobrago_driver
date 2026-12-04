import 'dart:async';

import 'package:cobrago_driver/core/sync/outbox_ticker.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the ticker emits every fifteen seconds while started and stops when '
      'stopped', () {
    fakeAsync((async) {
      final ticker = PeriodicOutboxTicker();
      var ticks = 0;
      final subscription = ticker.ticks.listen((_) => ticks++);

      ticker.start();
      async.elapse(const Duration(seconds: 15));
      expect(ticks, 1);

      async.elapse(const Duration(seconds: 30));
      expect(ticks, 3);

      ticker.stop();
      async.elapse(const Duration(minutes: 1));
      expect(ticks, 3);

      unawaited(subscription.cancel());
      unawaited(ticker.dispose());
      async.flushMicrotasks();
    });
  });
}
