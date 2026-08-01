import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../data/database/app_database.dart';
import '../../data/repositories/account_repository_impl.dart';
import '../../data/repositories/budget_repository_impl.dart';
import '../../data/repositories/category_repository_impl.dart';
import '../../data/repositories/expense_repository_impl.dart';
import '../../data/repositories/settings_repository_impl.dart';
import '../../data/services/export/backup_service.dart';
import '../../data/services/export/export_service.dart';
import '../../data/services/gemini/gemini_service.dart';
import '../../data/services/media/media_service.dart';
import '../../data/services/media/ocr_service.dart';
import '../../data/services/media/speech_service.dart';
import '../../domain/repositories/account_repository.dart';
import '../../domain/repositories/budget_repository.dart';
import '../../domain/repositories/category_repository.dart';
import '../../domain/repositories/expense_repository.dart';
import '../../domain/repositories/settings_repository.dart';
import 'settings_provider.dart';

/// The initialized database. Overridden at app startup with the real
/// [AppDatabase.instance].
final databaseProvider = Provider<AppDatabase>(
  (ref) => throw UnimplementedError('databaseProvider must be overridden.'),
);

/// Repository providers built on top of the database.
final expenseRepositoryProvider = Provider<ExpenseRepository>(
  (ref) => ExpenseRepositoryImpl(ref.watch(databaseProvider)),
);

final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => CategoryRepositoryImpl(ref.watch(databaseProvider)),
);

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => AccountRepositoryImpl(ref.watch(databaseProvider)),
);

final budgetRepositoryProvider = Provider<BudgetRepository>(
  (ref) => BudgetRepositoryImpl(ref.watch(databaseProvider)),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepositoryImpl(ref.watch(databaseProvider)),
);

/// Platform service providers.
final geminiServiceProvider = Provider<GeminiService?>((ref) {
  final settings = ref.watch(settingsProvider);
  if (!settings.hasGeminiKey) return null;
  return GeminiService(
    apiKey: settings.geminiApiKey!,
    model: settings.geminiModel,
  );
});

final ocrServiceProvider = Provider<OcrService>(
  (ref) => OcrService(),
);

final speechServiceProvider = Provider<SpeechService>(
  (ref) => SpeechService(),
);

final mediaServiceProvider = Provider<MediaService>(
  (ref) => MediaService(),
);

final exportServiceProvider = Provider<ExportService>(
  (ref) => ExportService(
    tempDirectoryProvider: () async {
      final dir = await _tempDir();
      return dir;
    },
  ),
);

final backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService(
    tempDirectoryProvider: () async {
      final dir = await _tempDir();
      return dir;
    },
  ),
);

Future<String> _tempDir() async {
  final directory = await getTemporaryDirectory();
  return directory.path;
}
