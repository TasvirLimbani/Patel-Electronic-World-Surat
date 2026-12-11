import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/app_settings.dart';

/// Business settings from `settings/get.php`.
final settingsProvider =
    AsyncNotifierProvider<SettingsController, AppSettings>(SettingsController.new);

class SettingsController extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() => ref.read(settingsRepositoryProvider).fetch();

  /// Saves, then reloads from the API so the screen shows what was stored.
  Future<void> save(AppSettings settings) async {
    await ref.read(settingsRepositoryProvider).save(settings);
    ref.invalidateSelf();
    await future;
  }
}

/// An unsaved colour being previewed in Settings (null = none).
final themePreviewProvider =
    NotifierProvider<ThemePreviewController, Color?>(ThemePreviewController.new);

class ThemePreviewController extends Notifier<Color?> {
  @override
  Color? build() => null;

  void preview(Color? color) => state = color;
}

/// The app's primary colour: a live preview if one is active, else the saved
/// theme colour from the API, else the last one seen (cached), else the
/// approved default.
final themeColorProvider = Provider<Color>((ref) {
  final preview = ref.watch(themePreviewProvider);
  if (preview != null) return preview;
  final fromApi = ref.watch(settingsProvider).value?.themeColor;
  final cached = ref.read(settingsRepositoryProvider).cachedThemeColor();
  return AppColors.parseHex(fromApi) ?? AppColors.parseHex(cached) ?? AppColors.primary;
});
