import 'package:flutter/foundation.dart' show kIsWeb;

/// Central configuration for the Patel Electronic World REST API.
///
/// The live host only answers over plain HTTP (HTTPS connections fail), so the
/// base URL deliberately uses `http://`. Change it here only.
///
/// Note: a page served over HTTPS cannot call an HTTP API (browsers block
/// "mixed content"). Host the PWA over HTTP, or enable HTTPS on the API and
/// update this value.
class ApiConstants {
  ApiConstants._();

  static const String _directBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://patelelectronicworld.soon.it/api/',
  );

  /// On a web build served over HTTPS (e.g. Vercel) the browser would block
  /// the plain-HTTP API as mixed content, so requests go to the same-origin
  /// `/api/` path, which `web/vercel.json` proxies to the real server.
  static String get baseUrl {
    if (kIsWeb &&
        Uri.base.scheme == 'https' &&
        !const bool.hasEnvironment('API_BASE_URL')) {
      return '${Uri.base.origin}/api/';
    }
    return _directBaseUrl;
  }

  static const Duration connectTimeout = Duration(seconds: 20);
  static const Duration receiveTimeout = Duration(seconds: 30);
  static const Duration sendTimeout = Duration(seconds: 30);

  static const int pageSize = 20;

  /// The server accepts at most 100 rows per page.
  static const int maxPageSize = 100;

  // Jobs
  static const String jobs = 'get.php';
  static const String jobOne = 'get_one.php';
  static const String checkJobNumber = 'check_jobnumber.php';
  static const String addJob = 'add.php';
  static const String editJob = 'edit.php';
  static const String deleteJob = 'delete.php';

  // Dashboard
  static const String dashboardDaily = 'dashboard/daily.php';
  static const String dashboardMonthly = 'dashboard/monthly.php';
  static const String dashboardTotal = 'dashboard/total.php';

  // Customers
  static const String customers = 'customers/get.php';
  static const String customerOne = 'customers/get_one.php';
  static const String addCustomer = 'customers/add.php';
  static const String editCustomer = 'customers/edit.php';
  static const String deleteCustomer = 'customers/delete.php';

  // Settings
  static const String settings = 'settings/get.php';
  static const String updateSettings = 'settings/update.php';

  // Auth
  static const String login = 'auth/login.php';

  /// Media service that stores job images (the same service the API uses
  /// for `image_url` previews). `POST /upload-url {filename, contentType}`
  /// returns a signed PUT `uploadUrl` and the `objectKey` to save on the job.
  static const String mediaBaseUrl = 'https://hf-media-api.tasvirlimbani333.workers.dev';
  static const String mediaUploadUrl = '/upload-url';
}
