import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/platform/native_input.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/ew_logo.dart';
import '../../../shared/widgets/sub_page_scaffold.dart';
import '../providers/auth_provider.dart';
import '../widgets/native_login_field.dart';

/// Screen 2: sign in with `auth/login.php`.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _nativeEmail = GlobalKey<NativeLoginFieldState>();
  final _nativePassword = GlobalKey<NativeLoginFieldState>();
  late final _email =
      TextEditingController(text: ref.read(authRepositoryProvider).rememberedEmail() ?? '');
  final _password = TextEditingController();
  bool _obscure = true;
  bool _remember = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    _nativeEmail.currentState?.blur();
    _nativePassword.currentState?.blur();
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref.read(authProvider.notifier).signIn(
            email: _email.text.trim(),
            password: _password.text,
            remember: _remember,
          );
      if (mounted) context.go('/dashboard');
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = ApiException.describe(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String? _validateEmail(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Enter your email or username' : null;

  String? _validatePassword(String? v) => (v == null || v.isEmpty) ? 'Enter your password' : null;

  Widget _eyeButton() => IconButton(
        tooltip: _obscure ? 'Show password' : 'Hide password',
        icon: Icon(
          _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          size: 20,
        ),
        onPressed: () => setState(() => _obscure = !_obscure),
      );

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final primary = Theme.of(context).colorScheme.primary;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.lavenderGradient),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: AutofillGroup(
                  child: Form(
                    key: _form,
                    child: Column(
                      children: [
                        const EwLogo(markSize: 64)
                            .animate()
                            .fadeIn(duration: 400.ms)
                            .scale(begin: const Offset(0.85, 0.85), curve: Curves.easeOutBack),
                        const SizedBox(height: 28),
                        Container(
                          padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: primary.withValues(alpha: 0.08),
                                blurRadius: 40,
                                offset: const Offset(0, 16),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text('Welcome Back!',
                                  textAlign: TextAlign.center,
                                  style: t.titleLarge?.copyWith(fontSize: 22)),
                              const SizedBox(height: 4),
                              Text('Sign in to continue',
                                  textAlign: TextAlign.center, style: t.bodySmall),
                              const SizedBox(height: 24),
                              if (needsNativeInput)
                                NativeLoginField(
                                  key: _nativeEmail,
                                  controller: _email,
                                  hint: 'Email / Username',
                                  icon: Icons.mail_outline_rounded,
                                  autocomplete: 'username',
                                  inputMode: 'email',
                                  onEnter: () => _nativePassword.currentState?.focus(),
                                  validator: _validateEmail,
                                )
                              else
                              TextFormField(
                                controller: _email,
                                keyboardType: TextInputType.emailAddress,
                                autofillHints: const [AutofillHints.email, AutofillHints.username],
                                textInputAction: TextInputAction.next,
                                decoration: const InputDecoration(
                                  hintText: 'Email / Username',
                                  prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
                                ),
                                validator: _validateEmail,
                              ),
                              const SizedBox(height: 14),
                              if (needsNativeInput)
                                NativeLoginField(
                                  key: _nativePassword,
                                  controller: _password,
                                  hint: 'Password',
                                  icon: Icons.lock_outline_rounded,
                                  autocomplete: 'current-password',
                                  enterKeyHint: 'go',
                                  obscure: _obscure,
                                  suffix: _eyeButton(),
                                  onEnter: _submit,
                                  validator: _validatePassword,
                                )
                              else
                              TextFormField(
                                controller: _password,
                                obscureText: _obscure,
                                autofillHints: const [AutofillHints.password],
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _submit(),
                                decoration: InputDecoration(
                                  hintText: 'Password',
                                  prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                                  suffixIcon: _eyeButton(),
                                ),
                                validator: _validatePassword,
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Checkbox(
                                    value: _remember,
                                    onChanged: (v) => setState(() => _remember = v ?? false),
                                  ),
                                  GestureDetector(
                                    onTap: () => setState(() => _remember = !_remember),
                                    child: Text('Remember me', style: t.bodySmall?.copyWith(
                                      color: AppColors.textPrimary,
                                    )),
                                  ),
                                ],
                              ),
                              AnimatedSize(
                                duration: const Duration(milliseconds: 200),
                                child: _error == null
                                    ? const SizedBox(width: double.infinity)
                                    : Container(
                                        margin: const EdgeInsets.only(top: 4, bottom: 8),
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: AppColors.reject.withValues(alpha: 0.08),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(Icons.error_outline_rounded,
                                                color: AppColors.reject, size: 18),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(_error!,
                                                  style: t.bodySmall
                                                      ?.copyWith(color: AppColors.reject)),
                                            ),
                                          ],
                                        ),
                                      ).animate().shakeX(hz: 4, amount: 4, duration: 350.ms),
                              ),
                              const SizedBox(height: 8),
                              PrimaryButton(label: 'Login', loading: _loading, onPressed: _submit),
                            ],
                          ),
                        ).animate(delay: 120.ms).fadeIn(duration: 400.ms).slideY(begin: 0.08),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
