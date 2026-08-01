/// Global constants shared across the app.
class AppConstants {
  AppConstants._();

  /// App display name.
  static const String appName = 'Ledger AI';

  /// Hive box names.
  static const String boxSettings = 'settings';
  static const String boxCategories = 'categories';
  static const String boxAccounts = 'accounts';
  static const String boxExpenses = 'expenses';
  static const String boxBudgets = 'budgets';

  /// Hive TypeAdapter type ids. Keep unique.
  static const int typeCategory = 1;
  static const int typeAccount = 2;
  static const int typeExpense = 3;
  static const int typeBudget = 4;
  static const int typeSettings = 5;

  /// Default Gemini model used for parsing.
  static const String defaultGeminiModel = 'gemini-2.0-flash';

  /// The "Other" category used as a fallback for unmatched AI categories.
  static const String fallbackCategoryName = 'Other';

  /// Maximum number of recent expenses shown on the dashboard.
  static const int dashboardRecentLimit = 6;

  /// Number of top merchants shown on the dashboard.
  static const int dashboardTopMerchantsLimit = 5;

  /// Maximum characters for AI parsed input to keep requests fast.
  static const int aiMaxInputLength = 4000;

  /// Backup file schema version.
  static const int backupVersion = 1;
}
