import 'dart:convert';

/// A signed-in session. The login response body is kept as-is in [serverData]
/// because its shape has not been confirmed yet; nothing reads fields from it.
class AuthSession {
  const AuthSession({required this.email, required this.signedInAt, this.serverData});

  final String email;
  final DateTime signedInAt;
  final Object? serverData;

  String encode() => jsonEncode({
        'email': email,
        'signed_in_at': signedInAt.toIso8601String(),
        'server_data': serverData,
      });

  static AuthSession? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      final email = m['email'] as String?;
      final at = DateTime.tryParse(m['signed_in_at'] as String? ?? '');
      if (email == null || at == null) return null;
      return AuthSession(email: email, signedInAt: at, serverData: m['server_data']);
    } catch (_) {
      return null;
    }
  }
}
