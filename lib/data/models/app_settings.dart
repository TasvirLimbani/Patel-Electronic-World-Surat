import '../../core/utils/json_utils.dart';

/// `settings/get.php` response `data`.
class AppSettings {
  const AppSettings({
    required this.businessName,
    required this.logoKey,
    required this.themeColor,
    required this.address,
    required this.phone,
    required this.email,
    this.updatedAt,
    this.logoUrl,
  });

  final String businessName;
  final String logoKey;
  final String themeColor;
  final String address;
  final String phone;
  final String email;
  final DateTime? updatedAt;
  final String? logoUrl;

  /// What to show for the logo: the API preview URL, or the key if it is a URL.
  String? get displayLogoUrl {
    if (logoUrl != null && logoUrl!.isNotEmpty) return logoUrl;
    if (logoKey.startsWith('http')) return logoKey;
    return null;
  }

  /// [logoKey] when it is a URL — used if the preview URL fails.
  String? get rawLogoUrl => logoKey.startsWith('http') ? logoKey : null;

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
        businessName: asString(json['business_name']),
        logoKey: asString(json['logo_key']),
        themeColor: asString(json['theme_color']),
        address: asString(json['address']),
        phone: asString(json['phone']),
        email: asString(json['email']),
        updatedAt: asDateTime(json['updated_at']),
        logoUrl: asStringOrNull(json['logo_url']),
      );

  /// Body for `settings/update.php` — the fields in the Postman collection.
  Map<String, dynamic> toUpdateJson() => {
        'business_name': businessName,
        'logo_key': logoKey,
        'theme_color': themeColor,
        'address': address,
        'phone': phone,
        'email': email,
      };
}
