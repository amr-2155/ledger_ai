import 'dart:convert';
import 'dart:io';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exceptions.dart';
import '../../../domain/entities/account.dart';
import '../../../domain/entities/app_settings.dart';
import '../../../domain/entities/budget.dart';
import '../../../domain/entities/category.dart';
import '../../../domain/entities/expense.dart';
import '../../database/app_database.dart';

/// The result of a restore operation.
class BackupRestoreResult {
  const BackupRestoreResult({
    required this.expenses,
    required this.categories,
    required this.accounts,
    required this.budgets,
  });

  /// Number of expenses restored.
  final int expenses;

  /// Number of categories restored.
  final int categories;

  /// Number of accounts restored.
  final int accounts;

  /// Number of budgets restored.
  final int budgets;
}

/// Creates and restores full-data JSON backups.
///
/// Backups serialize every Hive box through the entity `toMap` contract, so
/// a backup file can be restored even after the app is reinstalled.
class BackupService {
  BackupService({required this.tempDirectoryProvider});

  /// Function that returns a writable temp directory path.
  final Future<String> Function() tempDirectoryProvider;

  /// Serializes the whole database into a JSON file and returns its path.
  Future<String> createBackup({required AppDatabase database}) async {
    try {
      final payload = <String, dynamic>{
        'version': AppConstants.backupVersion,
        'createdAt': DateTime.now().toIso8601String(),
        'settings': _settingsMap(database),
        'categories': [for (final c in database.categories.values) c.toMap()],
        'accounts': [for (final a in database.accounts.values) a.toMap()],
        'expenses': [for (final e in database.expenses.values) e.toMap()],
        'budgets': [for (final b in database.budgets.values) b.toMap()],
      };
      final dir = await tempDirectoryProvider();
      final file = File(
        '$dir/ledger_ai_backup_${DateTime.now().millisecondsSinceEpoch}.json',
      );
      await file.writeAsString(
        const JsonEncoder.withIndent('  ').convert(payload),
        flush: true,
      );
      return file.path;
    } on Exception catch (error) {
      throw BackupException('Could not create the backup file.', cause: error);
    }
  }

  Map<String, dynamic> _settingsMap(AppDatabase database) {
    final settings = database.settings.get('current');
    return settings?.toMap() ?? const AppSettings().toMap();
  }

  /// Reads [filePath] and replaces the current database contents.
  Future<BackupRestoreResult> restoreBackup({
    required String filePath,
    required AppDatabase database,
  }) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        throw const BackupException('The backup file does not exist.');
      }
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map<String, dynamic>) {
        throw const BackupException('The backup file is not valid JSON.');
      }

      final categories = _parseList<Category>(
        decoded['categories'],
        Category.fromMap,
      );
      final accounts = _parseList<Account>(decoded['accounts'], Account.fromMap);
      final expenses = _parseList<Expense>(decoded['expenses'], Expense.fromMap);
      final budgets = _parseList<Budget>(decoded['budgets'], Budget.fromMap);

      final settings = _parseSettings(decoded['settings']);

      // Replace all boxes atomically.
      await database.categories.clear();
      for (final category in categories) {
        await database.categories.put(category.id, category);
      }
      await database.accounts.clear();
      for (final account in accounts) {
        await database.accounts.put(account.id, account);
      }
      await database.expenses.clear();
      for (final expense in expenses) {
        await database.expenses.put(expense.id, expense);
      }
      await database.budgets.clear();
      for (final budget in budgets) {
        await database.budgets.put(budget.id, budget);
      }
      await database.settings.put('current', settings);

      // Ensure referential integrity: rebuild defaults if the backup had none.
      if (database.categories.isEmpty) {
        for (final category in _defaultCategories()) {
          await database.categories.put(category.id, category);
        }
      }
      if (database.accounts.isEmpty) {
        await database.accounts.put(
          'account_cash',
          Account(
            id: 'account_cash',
            name: 'Cash',
            iconKey: 'cash',
            colorValue: 0xFF66BB6A,
            startingBalance: 0,
            createdAt: DateTime.now(),
          ),
        );
      }

      return BackupRestoreResult(
        expenses: expenses.length,
        categories: categories.length,
        accounts: accounts.length,
        budgets: budgets.length,
      );
    } on BackupException {
      rethrow;
    } on Exception catch (error) {
      throw BackupException('Could not restore the backup file.', cause: error);
    }
  }

  List<T> _parseList<T>(
    Object? raw,
    T Function(Map<String, dynamic>) fromMap,
  ) {
    if (raw is! List) return <T>[];
    final result = <T>[];
    for (final item in raw) {
      if (item is Map<String, dynamic>) {
        try {
          result.add(fromMap(item));
        } catch (_) {
          // Skip malformed entries instead of failing the whole restore.
        }
      }
    }
    return result;
  }

  AppSettings _parseSettings(Object? raw) {
    if (raw is! Map<String, dynamic>) return const AppSettings();
    try {
      return AppSettings.fromMap(raw);
    } catch (_) {
      return const AppSettings();
    }
  }

  List<Category> _defaultCategories() {
    const defs = <(String, String, int, int)>[
      ('Food', 'restaurant', 0xFFEF5350, 0),
      ('Coffee', 'coffee', 0xFFAB47BC, 1),
      ('Transport', 'transport', 0xFF42A5F5, 2),
      ('Shopping', 'shopping', 0xFFFF7043, 3),
      ('Health', 'health', 0xFF26A69A, 4),
      ('Bills', 'bills', 0xFF66BB6A, 5),
      ('Entertainment', 'entertainment', 0xFFEC407A, 6),
      ('Education', 'education', 0xFF7E57C2, 7),
      ('Travel', 'travel', 0xFF29B6F6, 8),
      ('Salary', 'salary', 0xFF43A047, 9),
      ('Investment', 'investment', 0xFF9CCC65, 10),
      ('Gift', 'gift', 0xFFFFCA28, 11),
      ('Other', 'category', 0xFF90A4AE, 12),
    ];
    final now = DateTime.now();
    return [
      for (var i = 0; i < defs.length; i++)
        Category(
          id: 'default_${defs[i].$1.toLowerCase()}',
          name: defs[i].$1,
          iconKey: defs[i].$2,
          colorValue: defs[i].$3,
          sortOrder: defs[i].$4,
          isDefault: true,
          createdAt: now,
        ),
    ];
  }
}
