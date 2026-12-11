import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_constants.dart';
import '../models/auth_session.dart';
import '../services/auth_service.dart';

/// How sign-in is performed. Only [api] exists today; other methods can be
/// added here without touching the UI.
enum AuthMethod { api }

class AuthConfig {
  AuthConfig._();

  static const AuthMethod method = AuthMethod.api;
}

class AuthRepository {
  AuthRepository(this._service, this._prefs);

  final AuthService _service;
  final SharedPreferences _prefs;

  /// Throws [ApiException] with the server's message when sign-in fails.
  Future<AuthSession> signIn({
    required String email,
    required String password,
    required bool remember,
  }) async {
    final data = switch (AuthConfig.method) {
      AuthMethod.api => await _service.login(email: email, password: password),
    };
    final session = AuthSession(email: email, signedInAt: DateTime.now(), serverData: data);
    if (remember) {
      await _prefs.setString(AppConstants.prefSession, session.encode());
      await _prefs.setString(AppConstants.prefRememberedEmail, email);
    } else {
      await _prefs.remove(AppConstants.prefSession);
      await _prefs.remove(AppConstants.prefRememberedEmail);
    }
    return session;
  }

  AuthSession? restore() => AuthSession.decode(_prefs.getString(AppConstants.prefSession));

  String? rememberedEmail() => _prefs.getString(AppConstants.prefRememberedEmail);

  Future<void> signOut() => _prefs.remove(AppConstants.prefSession);
}
