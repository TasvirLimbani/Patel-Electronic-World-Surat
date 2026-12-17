import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/customer_repository.dart';
import '../../data/repositories/dashboard_repository.dart';
import '../../data/repositories/job_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/customer_service.dart';
import '../../data/services/dashboard_service.dart';
import '../../data/services/job_service.dart';
import '../../data/services/media_upload_service.dart';
import '../../data/services/settings_service.dart';
import '../network/api_client.dart';

/// Overridden in main() with the loaded instance.
final sharedPrefsProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPrefsProvider must be overridden'),
);

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

final jobRepositoryProvider =
    Provider((ref) => JobRepository(JobService(ref.watch(apiClientProvider))));

final customerRepositoryProvider =
    Provider((ref) => CustomerRepository(
          CustomerService(ref.watch(apiClientProvider)),
          JobService(ref.watch(apiClientProvider)),
        ));

final dashboardRepositoryProvider =
    Provider((ref) => DashboardRepository(DashboardService(ref.watch(apiClientProvider))));

final settingsRepositoryProvider = Provider((ref) => SettingsRepository(
      SettingsService(ref.watch(apiClientProvider)),
      ref.watch(sharedPrefsProvider),
    ));

final authRepositoryProvider = Provider((ref) => AuthRepository(
      AuthService(ref.watch(apiClientProvider)),
      ref.watch(sharedPrefsProvider),
    ));

final mediaUploadServiceProvider = Provider((ref) => MediaUploadService());

/// true while the browser reports a network connection.
final isOnlineProvider = StreamProvider<bool>((ref) async* {
  final connectivity = Connectivity();
  bool online(List<ConnectivityResult> r) => r.any((c) => c != ConnectivityResult.none);
  yield online(await connectivity.checkConnectivity());
  yield* connectivity.onConnectivityChanged.map(online).distinct();
});
