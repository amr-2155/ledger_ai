import 'package:flutter/material.dart';

import '../../core/utils/date_formatter.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/expense.dart';
import 'category_avatar.dart';
import 'money_text.dart';

/// A list row for a single expense.
class ExpenseTile extends StatelessWidget {
  const ExpenseTile({
    super.key,
    required this.expense,
    this.category,
    this.locale = 'en',
    this.onTap,
    this.trailing,
  });

  final Expense expense;
  final Category? category;
  final String locale;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = Color(category?.colorValue ?? 0xFF90A4AE);
    final title = expense.merchant?.trim().isNotEmpty == true
        ? expense.merchant!.trim()
        : expense.note?.trim().isNotEmpty == true
            ? expense.note!.trim()
            : category?.name ?? (expense.type.label);
    final subtitle = <String>[
      DateFormatter.time(expense.dateTime, locale: locale),
      if (category != null) category!.name,
      if (expense.merchant?.trim().isNotEmpty == true &&
          expense.note?.trim().isNotEmpty == true)
        expense.note!.trim(),
    ].take(3).join(' · ');

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      leading: CategoryAvatar(
        iconKey: category?.iconKey ?? 'category',
        colorValue: color.toARGB32(),
        size: 44,
      ),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: subtitle.isEmpty
          ? null
          : Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
      trailing: trailing ??
          MoneyText(
            amount: expense.amount,
            currencyCode: expense.currency,
            locale: locale,
            color: expense.type.label == 'Income'
                ? scheme.tertiary
                : null,
          ),
    );
  }
}
