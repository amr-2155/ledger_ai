import '../../domain/entities/category.dart';

/// The built-in category set seeded on first run.
///
/// Icons reference [IconRegistry] keys and colors are Material palette
/// values. Users can rename, re-color and delete these, but the AI parser is
/// trained on their names so the canonical list stays aligned with the
/// Gemini prompt.
class DefaultCategories {
  DefaultCategories._();

  /// Builds the default category list with the current timestamp.
  static List<Category> build({required DateTime now}) {
    const defs = <(String, String, int, int)>[
      // name, iconKey, colorValue, sortOrder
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

  /// The category names used by the AI parser. Kept in sync with the
  /// Gemini prompt so parsed categories map onto real categories.
  static List<String> get names => [
        'Food',
        'Coffee',
        'Transport',
        'Shopping',
        'Health',
        'Bills',
        'Entertainment',
        'Education',
        'Travel',
        'Salary',
        'Investment',
        'Gift',
        'Other',
      ];
}
