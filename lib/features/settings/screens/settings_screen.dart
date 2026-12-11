import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/breakpoints.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/app_settings.dart';
import '../../../shared/animations/entrance.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_header.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/ew_logo.dart';
import '../../../shared/widgets/form_fields.dart';
import '../../../shared/widgets/network_picture.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/sub_page_scaffold.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/settings_providers.dart';
import '../widgets/theme_color_picker.dart';

/// Screen 12: business profile + theme from `settings/get.php`, saved with
/// `settings/update.php`.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(settingsProvider);
    final desktop = Breakpoints.isDesktop(context);

    Widget body;
    if (async.hasValue) {
      // Re-create the form whenever fresh data arrives from the API.
      body = _SettingsForm(
        key: ValueKey(async.value!.updatedAt ?? async.value.hashCode),
        settings: async.value!,
        refreshing: async.isLoading,
        error: async.hasError ? async.error : null,
      );
    } else if (async.hasError) {
      body = ErrorState(error: async.error!, onRetry: () => ref.invalidate(settingsProvider));
    } else {
      body = const SkeletonList(count: 4);
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          TabHeader(
            title: 'Settings',
            subtitle: 'Business profile & preferences',
            actions: [
              IconButton(
                tooltip: 'Reload from server',
                icon: const Icon(Icons.refresh_rounded),
                onPressed: async.isLoading ? null : () => ref.invalidate(settingsProvider),
              ),
              if (desktop) const SizedBox(width: 4),
            ],
          ),
          Expanded(child: body),
        ],
      ),
    );
  }
}

class _SettingsForm extends ConsumerStatefulWidget {
  const _SettingsForm({super.key, required this.settings, required this.refreshing, this.error});

  final AppSettings settings;
  final bool refreshing;
  final Object? error;

  @override
  ConsumerState<_SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends ConsumerState<_SettingsForm> {
  final _form = GlobalKey<FormState>();
  late final s = widget.settings;
  late final _name = TextEditingController(text: s.businessName);
  late final _logo = TextEditingController(text: s.logoKey);
  late final _address = TextEditingController(text: s.address);
  late final _phone = TextEditingController(text: s.phone);
  late final _email = TextEditingController(text: s.email);
  late Color _color =
      AppColors.parseHex(s.themeColor) ?? ref.read(themeColorProvider);
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _logo, _address, _phone, _email]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _colorChanged => AppColors.toHex(_color) != s.themeColor.toUpperCase();

  void _pickColor(Color c) {
    setState(() => _color = c);
    // Live preview across the whole app until saved or discarded.
    ref.read(themePreviewProvider.notifier).preview(_colorChanged ? c : null);
  }

  void _discardColor() {
    final saved = AppColors.parseHex(s.themeColor);
    if (saved != null) setState(() => _color = saved);
    ref.read(themePreviewProvider.notifier).preview(null);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final updated = AppSettings(
      businessName: _name.text.trim(),
      logoKey: _logo.text.trim(),
      themeColor: AppColors.toHex(_color),
      address: _address.text.trim(),
      phone: _phone.text.trim(),
      email: _email.text.trim(),
    );
    try {
      await ref.read(settingsProvider.notifier).save(updated);
      ref.read(themePreviewProvider.notifier).preview(null);
      if (mounted) showAppSnack(context, 'Settings saved');
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showAppSnack(context, ApiException.describe(e), error: true);
      }
    }
  }

  Future<void> _logout() async {
    final ok = await showConfirmDialog(
      context,
      title: 'Log out?',
      message: 'You will need to sign in again to use the app.',
      confirmLabel: 'Logout',
      icon: Icons.logout_rounded,
    );
    if (!ok) return;
    ref.read(themePreviewProvider.notifier).preview(null);
    await ref.read(authProvider.notifier).signOut();
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final desktop = Breakpoints.isDesktop(context);
    final session = ref.watch(authProvider);
    const gap = SizedBox(height: 14);

    final profile = AppCard(
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.lightBlue,
              borderRadius: BorderRadius.circular(16),
            ),
            child: s.displayLogoUrl != null
                ? NetworkPicture(
                    url: s.displayLogoUrl!,
                    fallbackUrl: s.rawLogoUrl,
                    fit: BoxFit.contain,
                    radius: 10,
                    placeholder: const Center(child: EwMark(size: 30)),
                  )
                : const Center(child: EwMark(size: 30)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.businessName.isEmpty ? AppConstants.appName : s.businessName,
                    style: t.titleMedium),
                if (s.phone.isNotEmpty) Text(s.phone, style: t.bodySmall),
                if (s.updatedAt != null)
                  Text('Last saved ${Fmt.dateTime(s.updatedAt)}', style: t.labelSmall),
              ],
            ),
          ),
          if (widget.refreshing)
            const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
        ],
      ),
    );

    final business = AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CardHeader(title: 'Business Profile'),
          const SizedBox(height: 14),
          AppTextField(
            label: 'Business Name',
            required: true,
            controller: _name,
            validator: (v) => Validators.required(v, 'Business name'),
          ),
          gap,
          AppTextField(
            label: 'Logo (URL or storage key)',
            controller: _logo,
            hint: 'https://… or uploads/…/logo.png',
            keyboardType: TextInputType.url,
          ),
          gap,
          AppTextField(
            label: 'Address',
            controller: _address,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
          ),
          gap,
          AppTextField(label: 'Phone', controller: _phone, keyboardType: TextInputType.phone),
          gap,
          AppTextField(
            label: 'Email',
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            validator: Validators.email,
          ),
        ],
      ),
    );

    final theme = AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardHeader(
            title: 'Theme Color',
            subtitle: _colorChanged ? 'Previewing — save to keep it' : 'Applied across the app',
            trailing: _colorChanged
                ? TextButton(onPressed: _discardColor, child: const Text('Discard'))
                : null,
          ),
          const SizedBox(height: 14),
          ThemeColorPicker(value: _color, onChanged: _pickColor),
          const SizedBox(height: 14),
          ThemePreview(color: _color),
        ],
      ),
    );

    final about = AppCard(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.info_outline_rounded),
            title: const Text('About App'),
            subtitle: Text('Version ${AppConstants.version}'),
          ),
          ListTile(
            leading: const Icon(Icons.cloud_outlined),
            title: const Text('Server'),
            subtitle: Text(ApiConstants.baseUrl, style: t.labelSmall),
          ),
          if (session != null)
            ListTile(
              leading: const Icon(Icons.person_outline_rounded),
              title: const Text('Signed in as'),
              subtitle: Text(session.email),
            ),
          const Divider(indent: 16, endIndent: 16),
          ListTile(
            leading: const Icon(Icons.logout_rounded, color: AppColors.reject),
            title: const Text('Logout', style: TextStyle(color: AppColors.reject)),
            onTap: _logout,
          ),
        ],
      ),
    );

    final save = PrimaryButton(label: 'Save Settings', loading: _saving, onPressed: _save);

    final errorBanner = widget.error == null
        ? null
        : ErrorState(
            error: widget.error!,
            compact: true,
            onRetry: () => ref.invalidate(settingsProvider),
          );

    final content = desktop
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: Column(children: [
                  ?errorBanner,
                  profile.entrance(),
                  gap,
                  business.entrance(index: 1),
                  gap,
                  save,
                ]),
              ),
              const SizedBox(width: 18),
              Expanded(
                flex: 2,
                child: Column(children: [theme.entrance(index: 2), gap, about.entrance(index: 3)]),
              ),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (errorBanner != null) ...[errorBanner, gap],
              profile.entrance(),
              gap,
              business.entrance(index: 1),
              gap,
              theme.entrance(index: 2),
              gap,
              save,
              gap,
              about.entrance(index: 3),
            ],
          );

    return Form(
      key: _form,
      child: SingleChildScrollView(
        padding: desktop
            ? const EdgeInsets.fromLTRB(32, 8, 32, 40)
            : const EdgeInsets.fromLTRB(16, 14, 16, 30),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: content,
          ),
        ),
      ),
    );
  }
}
