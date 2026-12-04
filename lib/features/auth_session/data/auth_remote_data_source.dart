import 'package:cobrago_driver/core/network/idempotency_interceptor.dart';
import 'package:cobrago_driver/features/auth_session/data/device_session_model.dart';
import 'package:cobrago_driver/features/auth_session/data/sign_in_response_model.dart';
import 'package:dio/dio.dart';

/// The four auth routes of `API_CONTRACT_MAP.md` rows 1 to 4.
///
/// The sign-out calls take the token explicitly: the repository clears the
/// stored token first, so it can no longer come from the store.
class AuthRemoteDataSource {
  const AuthRemoteDataSource(this._dio);

  final Dio _dio;

  Future<SignInResponseModel> signIn({
    required String identifier,
    required String password,
  }) async {
    final response = await _dio.post<Object?>(
      '/auth/login',
      data: {'identifier': identifier, 'password': password},
    );
    return SignInResponseModel.fromJson(_object(response.data));
  }

  Future<List<DeviceSessionModel>> listSessions() async {
    final response = await _dio.get<Object?>('/auth/sessions');
    final data = response.data;
    if (data is! List) {
      throw const FormatException('The sessions response is not a list.');
    }
    return [
      for (final item in data)
        DeviceSessionModel.fromJson(item as Map<String, dynamic>),
    ];
  }

  Future<void> signOut({
    required String token,
    required String idempotencyKey,
  }) {
    return _delete('/auth/sessions/current', token, idempotencyKey);
  }

  Future<void> signOutEverywhere({
    required String token,
    required String idempotencyKey,
  }) {
    return _delete('/auth/sessions', token, idempotencyKey);
  }

  Future<void> _delete(
    String path,
    String token,
    String idempotencyKey,
  ) async {
    await _dio.delete<Object?>(
      path,
      options: Options(
        headers: {'Authorization': 'Bearer $token'},
        extra: {IdempotencyInterceptor.extraKey: idempotencyKey},
      ),
    );
  }

  Map<String, dynamic> _object(Object? data) {
    if (data is! Map<String, dynamic>) {
      throw const FormatException('The response data is not an object.');
    }
    return data;
  }
}
