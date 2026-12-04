import 'package:cobrago_driver/core/sync/drift/outbox_database.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'the drift outbox database opens in memory and creates the schema',
    () async {
      final database = OutboxDatabase.inMemory();
      addTearDown(database.close);

      expect(await database.select(database.outboxRows).get(), isEmpty);
      expect(database.schemaVersion, 1);
    },
  );
}
