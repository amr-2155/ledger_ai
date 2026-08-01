import 'package:hive_ce_flutter/hive_flutter.dart';

import '../../core/constants/app_constants.dart';
import '../../domain/entities/account.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/entities/budget.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/expense.dart';
import '../adapters/account_adapter.dart';
import '../adapters/app_settings_adapter.dart';
import '../adapters/budget_adapter.dart';
import '../adapters/category_adapter.dart';
import '../adapters/expense_adapter.dart';

/// Owns the Hive boxes backing the entire app.
///
/// [init] must be called once before the widget tree is built (in `main`).
/// It registers the type adapters, opens every box and seeds first-run data.
class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  late final Box<Category> categories;
  late final Box<Account> accounts;
  late final Box<Expense> expenses;
  late final Box<Budget> budgets;
  late final Box<AppSettings> settings;

  bool _initialized = false;

  /// Whether [init] completed successfully.
  bool get isInitialized => _initialized;

  /// Opens the database, registers adapters and seeds defaults.
  Future<void> init() async {
    if (_initialized) return;
    await Hive.initFlutter();

    Hive.registerAdapter(CategoryAdapter());
    Hive.registerAdapter(AccountAdapter());
    Hive.registerAdapter(ExpenseAdapter());
    Hive.registerAdapter(BudgetAdapter());
    Hive.registerAdapter(AppSettingsAdapter());

    categories = await Hive.openBox<Category>(AppConstants.boxCategories);
    accounts = await Hive.openBox<Account>(AppConstants.boxAccounts);
    expenses = await Hive.openBox<Expense>(AppConstants.boxExpenses);
    budgets = await Hive.openBox<Budget>(AppConstants.boxBudgets);
    settings = await Hive.openBox<AppSettings>(AppConstants.boxSettings);

    _seedIfNeeded();
    _initialized = true;
  }

  /// Seeds default categories, a default account and settings on first run.
  void _seedIfNeeded() {
    if (categories.isEmpty) {
      final now = DateTime.now();
      for (final category in _defaultCategories(now)) {
        categories.put(category.id, category);
      }
    }
    if (accounts.isEmpty) {
      accounts.put(
        'account_cash',
        Account(
          id: 'account_cash',
          name: 'Cash',
          iconKey: 'cash',
          colorValue: 0xFF66BB6A,
          startingBalance: 0,
          currency: null,
          createdAt: DateTime.now(),
        ),
      );
    }
    if (!settings.containsKey('current')) {
      settings.put('current', const AppSettings());
    }
  }

  List<Category> _defaultCategories(DateTime now) {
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
