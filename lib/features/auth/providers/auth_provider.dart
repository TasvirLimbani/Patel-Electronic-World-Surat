import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../../../data/models/auth_session.dart';

/// The signed-in session, or null. Restored synchronously from storage.
final authProvider = NotifierProvider<AuthController, AuthSession?>(AuthController.new);

class AuthController extends Notifier<AuthSession?> {
  @override
  AuthSession? build() => ref.read(authRepositoryProvider).restore();

  Future<void> signIn({
    required String email,
    required String password,
    required bool remember,
  }) async {
    state = await ref.read(authRepositoryProvider).signIn(
          email: email,
          password: password,
          remember: remember,
        );
  }

  Future<void> signOut() async {
    await ref.read(authRepositoryProvider).signOut();
    state = null;
  }
}
