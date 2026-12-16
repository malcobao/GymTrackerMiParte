import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'application/container.dart';
import 'application/helpers_db/open_database.dart';
import 'application/presentation/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final db = await openAppDatabase();
  runApp(
    // The ProviderScope holds the state of every provider of the app.
    ProviderScope(
      overrides: appOverrides(db, prefs),
      retry: noRetry,
      child: const GymTrackerApp(),
    ),
  );
}
