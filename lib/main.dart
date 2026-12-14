import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/app_controller.dart';
import 'core/errors/app_exception.dart';
import 'core/storage/shared_prefs_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (details) {
    if (kDebugMode) {
      FlutterError.presentError(details);
    }
  };
  ErrorWidget.builder = (details) {
    return const Material(
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'This demonstration screen hit a problem. Go back and try again.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  };
  final storage = SharedPrefsStorage();
  final initial = await storage.load();
  runApp(
    ProviderScope(
      overrides: [
        storageProvider.overrideWithValue(storage),
        initialStateProvider.overrideWithValue(initial),
      ],
      child: const NovaApp(),
    ),
  );
}

/// Exposed for tests that need the same friendly mapping.
String describeFailure(Object error) => friendlyError(error);
