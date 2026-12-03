import 'package:cobrago_driver/core/storage/token_store.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockSecureStorage extends Mock implements FlutterSecureStorage {}

void main() {
  late MockSecureStorage storage;
  late TokenStore tokenStore;

  setUp(() {
    storage = MockSecureStorage();
    tokenStore = TokenStore(storage);
  });

  test(
    'the token store writes and reads through flutter_secure_storage',
    () async {
      when(
        () => storage.write(
          key: any(named: 'key'),
          value: any(named: 'value'),
        ),
      ).thenAnswer((_) async {});
      when(
        () => storage.read(key: any(named: 'key')),
      ).thenAnswer((_) async => 'stored-token');

      await tokenStore.writeToken('stored-token');
      final read = await tokenStore.readToken();

      expect(read, 'stored-token');
      verify(
        () => storage.write(key: 'auth_token', value: 'stored-token'),
      ).called(1);
      verify(() => storage.read(key: 'auth_token')).called(1);
    },
  );

  test('clear removes the token', () async {
    when(
      () => storage.delete(key: any(named: 'key')),
    ).thenAnswer((_) async {});

    await tokenStore.clearToken();

    verify(() => storage.delete(key: 'auth_token')).called(1);
  });

  test('the pending-revoke token is kept under its own secure key', () async {
    when(
      () => storage.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => storage.read(key: any(named: 'key')),
    ).thenAnswer((_) async => 'revoked-token');
    when(
      () => storage.delete(key: any(named: 'key')),
    ).thenAnswer((_) async {});

    await tokenStore.writePendingRevokeToken('revoked-token');
    expect(await tokenStore.readPendingRevokeToken(), 'revoked-token');
    await tokenStore.clearPendingRevokeToken();

    verify(
      () => storage.write(
        key: 'auth_pending_revoke_token',
        value: 'revoked-token',
      ),
    ).called(1);
    verify(
      () => storage.read(key: 'auth_pending_revoke_token'),
    ).called(1);
    verify(
      () => storage.delete(key: 'auth_pending_revoke_token'),
    ).called(1);
  });

  test('the token store keeps the token in secure storage only', () async {
    when(
      () => storage.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenAnswer((_) async {});

    await tokenStore.writeToken('stored-token');

    // The store's only dependency is FlutterSecureStorage, so every write
    // goes through the secure platform store (T-SEC-01).
    verify(
      () => storage.write(key: 'auth_token', value: 'stored-token'),
    ).called(1);
    verifyNoMoreInteractions(storage);
  });
}
