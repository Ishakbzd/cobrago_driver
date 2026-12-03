/// The `data` object of `POST /auth/login`, limited to the one field the app
/// can trust today (Q-012).
///
/// `account` is deliberately ignored: its approved schema is the customer
/// account, and the driver account shape is an open question. When Q-012 is
/// answered the model grows the real fields and the fixture is rewritten
/// first.
class SignInResponseModel {
  const SignInResponseModel({required this.token});

  factory SignInResponseModel.fromJson(Map<String, dynamic> json) {
    final token = json['token'];
    if (token is! String || token.isEmpty) {
      throw const FormatException('The sign-in response has no token.');
    }
    return SignInResponseModel(token: token);
  }

  final String token;
}
