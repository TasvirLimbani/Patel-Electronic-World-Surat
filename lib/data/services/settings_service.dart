import '../../core/constants/api_constants.dart';
import '../../core/network/api_client.dart';
import '../../core/utils/json_utils.dart';
import '../models/app_settings.dart';

/// Endpoints 14–15: settings.
class SettingsService {
  SettingsService(this._api);

  final ApiClient _api;

  Future<AppSettings> get() async {
    final data = await _api.get(ApiConstants.settings);
    return AppSettings.fromJson(asMap(data));
  }

  Future<dynamic> update(AppSettings settings) =>
      _api.put(ApiConstants.updateSettings, settings.toUpdateJson());
}
