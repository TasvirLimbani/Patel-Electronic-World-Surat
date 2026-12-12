import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/providers/core_providers.dart';
import 'shared/animations/browser_back.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  BrowserBack.init();
  final prefs = await SharedPreferences.getInstance();
  await initializeDateFormatting('en_IN');

  runApp(
    ProviderScope(
      overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
      // Show API errors immediately instead of silently retrying in the background.
      retry: (retryCount, error) => null,
      child: const ElectronicWorldApp(),
    ),
  );
} 
