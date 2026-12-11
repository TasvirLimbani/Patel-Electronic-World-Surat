import '../../core/constants/api_constants.dart';
import '../../core/network/api_client.dart';

/// `POST auth/login.php` with `{email, password}` (from the Postman "Auth"
/// folder). The success body's fields are not confirmed, so the raw `data` is
/// returned untouched; success is decided by the API envelope alone.
class AuthService {
  AuthService(this._api);

  final ApiClient _api;

  Future<Object?> login({required String email, required String password}) async {
    return await _api.post(ApiConstants.login, {'email': email, 'password': password});
  }
}
