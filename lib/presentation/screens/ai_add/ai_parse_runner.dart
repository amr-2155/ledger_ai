import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/entities/ai_parsed_expense.dart';
import '../../../domain/entities/category.dart';
import '../../providers/app_providers.dart';
import '../../providers/settings_provider.dart';
import '../expense_form/expense_form_screen.dart';

/// Shared orchestration for the AI add flow.
///
/// Takes a validated [AiParsedExpense], resolves the parsed category against
/// the user's category list (creating it on the fly when unknown), normalizes
/// the date and finally opens the expense form as a confirmation screen.
class AiParseRunner {
  AiParseRunner._();

  /// Navigates to the expense form with the parsed values pre-filled.
  static Future<void> openConfirmation(
    BuildContext context,
    WidgetRef ref, {
    required String rawInput,
    required String source,
    required AiParsedExpense parsed,
  }) async {
    final settings = ref.read(settingsProvider);
    final categoryId = await resolveCategoryId(ref, parsed.category);
    final date = resolveDate(parsed.date);
    final draft = parsed.convertToExpense(
      resolvedCategoryId: categoryId,
      resolvedDate: date,
      accountId: settings.defaultAccountId,
      defaultCurrency: settings.currency,
    );
    if (!context.mounted) return;
    await context.push(
      '/expense/form',
      extra: ExpenseFormArgs(
        initial: draft,
        aiContext: AiFormContext(
          rawInput: rawInput,
          source: source,
          parsed: parsed,
        ),
      ),
    );
  }

  /// Matches [categoryName] against the stored categories, creating a new
  /// one when no match exists. Returns null when no name was provided.
  static Future<String?> resolveCategoryId(
    WidgetRef ref,
    String? categoryName,
  ) async {
    if (categoryName == null || categoryName.trim().isEmpty) return null;
    final normalized = categoryName.trim().toLowerCase();
    final repository = ref.read(categoryRepositoryProvider);
    final existing = repository
        .getAll()
        .where((category) => category.name.toLowerCase() == normalized)
        .toList();
    if (existing.isNotEmpty) return existing.first.id;

    final created = await repository.save(
      Category(
        id: '',
        name: _titleCase(categoryName.trim()),
        iconKey: 'category',
        colorValue: _colorFor(normalized),
        sortOrder: 999,
        createdAt: DateTime.now(),
      ),
    );
    return created.id;
  }

  /// Normalizes the model's date value into a concrete [DateTime].
  static DateTime resolveDate(String? date) {
    final now = DateTime.now();
    if (date == null || date.trim().isEmpty || date.trim().toLowerCase() == 'today') {
      return now;
    }
    if (date.trim().toLowerCase() == 'yesterday') {
      return now.subtract(const Duration(days: 1));
    }
    final parsed = DateTime.tryParse(date.trim());
    return parsed ?? now;
  }

  static String _titleCase(String value) {
    if (value.isEmpty) return value;
    return value.split(' ').map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1);
    }).join(' ');
  }

  static int _colorFor(String normalized) {
    const palette = [
      0xFFEF5350, 0xFFAB47BC, 0xFF42A5F5, 0xFFFF7043, 0xFF26A69A,
      0xFF66BB6A, 0xFFEC407A, 0xFF7E57C2, 0xFF29B6F6, 0xFFFFCA28,
    ];
    return palette[normalized.hashCode.abs() % palette.length];
  }
}
