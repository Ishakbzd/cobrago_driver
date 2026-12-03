import 'dart:convert';
import 'dart:io';

import 'package:cobrago_driver/features/auth_session/data/sign_in_response_model.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _data() {
  final envelope =
      jsonDecode(
            File(
              'test/fixtures/api/auth/login_success.json',
            ).readAsStringSync(),
          )
          as Map<String, dynamic>;
  return envelope['data'] as Map<String, dynamic>;
}

void main() {
  test('the sign-in model reads the token and ignores the account object', () {
    final model = SignInResponseModel.fromJson(_data());

    expect(model.token, '1|auth-fixture-token-value');
  });

  test('the sign-in model rejects a body without a token', () {
    expect(
      () => SignInResponseModel.fromJson({
        'account': {'id': 7, 'type': 'customer'},
      }),
      throwsFormatException,
    );
  });

  test('the sign-in model rejects an empty token', () {
    expect(
      () => SignInResponseModel.fromJson({'token': ''}),
      throwsFormatException,
    );
  });
}
