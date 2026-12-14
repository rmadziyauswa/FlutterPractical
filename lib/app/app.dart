import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/persisted_state.dart';
import '../core/theme/app_theme.dart';
import 'app_config.dart';
import 'app_controller.dart';
import 'router.dart';

class NovaApp extends ConsumerWidget {
  const NovaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preference = ref.watch(appControllerProvider).themePreference;
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: AppConfig.name,
      debugShowCheckedModeBanner: false,
      theme: buildNovaTheme(brightness: Brightness.light),
      darkTheme: buildNovaTheme(brightness: Brightness.dark),
      themeMode: switch (preference) {
        NovaThemePreference.system => ThemeMode.system,
        NovaThemePreference.light => ThemeMode.light,
        NovaThemePreference.dark => ThemeMode.dark,
      },
      routerConfig: router,
    );
  }
}
