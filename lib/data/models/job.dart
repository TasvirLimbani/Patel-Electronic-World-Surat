import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/json_utils.dart';

/// The three statuses the API stores. Unknown values are kept as raw text.
enum JobStatus {
  pending('pending', 'Pending', AppColors.pending, Icons.schedule_rounded),
  cash('cash', 'Cash', AppColors.success, Icons.check_circle_rounded),
  reject('reject', 'Reject', AppColors.reject, Icons.cancel_rounded);

  const JobStatus(this.apiValue, this.label, this.color, this.icon);

  final String apiValue;
  final String label;
  final Color color;
  final IconData icon;

  static JobStatus? fromApi(String? value) {
    final v = (value ?? '').trim().toLowerCase();
    for (final s in JobStatus.values) {
      if (s.apiValue == v) return s;
    }
    return null;
  }
}

/// A row from `get.php` / `get_one.php` (also embedded in customer details).
class Job {
  const Job({
    required this.id,
    required this.amount,
    required this.carName,
    required this.statusRaw,
    required this.category,
    required this.image,
    required this.jobNumber,
    required this.ownerName,
    required this.ownerPhone,
    required this.createdAt,
    required this.imageKey,
    required this.imageUrl,
  });

  final int id;
  final double amount;
  final String carName;
  final String statusRaw;
  final String category;
  final String image;
  final String jobNumber;
  final String ownerName;
  final String ownerPhone;
  final DateTime? createdAt;
  final String imageKey;
  final String? imageUrl;

  JobStatus? get status => JobStatus.fromApi(statusRaw);

  /// Best URL to display: the API's preview URL, otherwise the stored image value
  /// if it is already a URL.
  String? get displayImageUrl {
    if (imageUrl != null && imageUrl!.isNotEmpty) return imageUrl;
    for (final v in [image, imageKey]) {
      if (v.startsWith('http://') || v.startsWith('https://')) return v;
    }
    return null;
  }

  /// The stored image value when it is itself a URL (fallback if the
  /// preview URL fails).
  String? get rawImageUrl {
    for (final v in [image, imageKey]) {
      if (v.startsWith('http://') || v.startsWith('https://')) return v;
    }
    return null;
  }

  bool get hasImageReference => image.isNotEmpty || imageKey.isNotEmpty || imageUrl != null;

  factory Job.fromJson(Map<String, dynamic> json) => Job(
        id: asInt(json['id']),
        amount: asDouble(json['amount']),
        carName: asString(json['carname']),
        statusRaw: asString(json['status']),
        category: asString(json['category']),
        image: asString(json['image']),
        jobNumber: asString(json['jobnumber']),
        ownerName: asString(json['owner_name']),
        ownerPhone: asString(json['owner_phone']),
        createdAt: asDateTime(json['created_at']),
        imageKey: asString(json['image_key']),
        imageUrl: asStringOrNull(json['image_url']),
      );
}

/// Body for `add.php` — exactly the fields in the Postman collection.
class JobInput {
  const JobInput({
    required this.amount,
    required this.carName,
    required this.status,
    required this.category,
    required this.image,
    required this.jobNumber,
    required this.ownerName,
    required this.ownerPhone,
  });

  final String amount;
  final String carName;
  final JobStatus status;
  final String category;
  final String image;
  final String jobNumber;
  final String ownerName;
  final String ownerPhone;

  Map<String, dynamic> toJson() => {
        'amount': amount,
        'carname': carName,
        'status': status.apiValue,
        'category': category,
        'image': image,
        'jobnumber': jobNumber,
        'owner_name': ownerName,
        'owner_phone': ownerPhone,
      };

  /// Only the fields that differ from [original], for `edit.php` (which accepts
  /// partial updates, e.g. `{"id":1,"amount":"3500.00","status":"cash"}`).
  Map<String, dynamic> changesFrom(Job original) {
    final changes = <String, dynamic>{};
    final current = toJson();
    final before = <String, dynamic>{
      'amount': original.amount.toStringAsFixed(2),
      'carname': original.carName,
      'status': original.statusRaw,
      'category': original.category,
      'image': original.image,
      'jobnumber': original.jobNumber,
      'owner_name': original.ownerName,
      'owner_phone': original.ownerPhone,
    };
    current.forEach((key, value) {
      if (value != before[key]) changes[key] = value;
    });
    return changes;
  }
}
