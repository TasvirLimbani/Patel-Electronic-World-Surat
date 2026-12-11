import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_constants.dart';
import '../models/app_settings.dart';
import '../services/settings_service.dart';

class SettingsRepository {
  SettingsRepository(this._service, this._prefs);

  final SettingsService _service;
  final SharedPreferences _prefs;

  /// Fetches from the API and remembers the theme colour so the next launch
  /// starts in the right colour before the network answers.
  Future<AppSettings> fetch() async {
    final settings = await _service.get();
    if (settings.themeColor.isNotEmpty) {
      await _prefs.setString(AppConstants.prefThemeColor, settings.themeColor);
    }
    return settings;
  }

  Future<void> save(AppSettings settings) => _service.update(settings);

  String? cachedThemeColor() => _prefs.getString(AppConstants.prefThemeColor);
}
