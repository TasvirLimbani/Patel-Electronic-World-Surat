import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'validators.dart';

class ContactLauncher {
  ContactLauncher._();

  static Future<void> call(BuildContext context, String phone) async {
    final digits = Validators.localDigits(phone);
    await _open(context, Uri(scheme: 'tel', path: '+91$digits'), 'Could not start a call');
  }

  static Future<void> whatsApp(BuildContext context, String phone, {String? text}) async {
    final digits = Validators.localDigits(phone);
    final uri = Uri.parse('https://wa.me/91$digits').replace(
      queryParameters: text == null || text.isEmpty ? null : {'text': text},
    );
    await _open(context, uri, 'Could not open WhatsApp');
  }

  static Future<void> _open(BuildContext context, Uri uri, String failure) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) messenger?.showSnackBar(SnackBar(content: Text(failure)));
    } catch (_) {
      messenger?.showSnackBar(SnackBar(content: Text(failure)));
    }
  }
}
