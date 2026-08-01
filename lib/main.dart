import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'data/database/app_database.dart';
import 'domain/enums/theme_mode_preference.dart';
import 'presentation/providers/app_providers.dart';
import 'presentation/providers/settings_provider.dart';
import 'presentation/shell/app_router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ar');
  await AppDatabase.instance.init();
  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(AppDatabase.instance),
      ],
      child: const LedgerAiApp(),
    ),
  );
}

/// The root widget: wires the reactive settings into the MaterialApp theme.
class LedgerAiApp extends ConsumerWidget {
  const LedgerAiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final themeMode = switch (settings.themeMode) {
      ThemeModePreference.system => ThemeMode.system,
      ThemeModePreference.light => ThemeMode.light,
      ThemeModePreference.dark => ThemeMode.dark,
    };

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(dynamicColor: settings.useDynamicColor),
      darkTheme: AppTheme.dark(dynamicColor: settings.useDynamicColor),
      themeMode: themeMode,
      routerConfig: appRouter,
    );
  }
}
