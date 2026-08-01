import '../../domain/entities/expense.dart';
import '../../domain/enums/expense_type.dart';

/// A monthly aggregate used by the trend chart.
class MonthlyTotal {
  const MonthlyTotal({
    required this.month,
    required this.total,
    required this.expenseTotal,
  });

  /// First day of the month.
  final DateTime month;

  /// Net total (income minus expenses) for the month.
  final double total;

  /// Expenses-only total for the month.
  final double expenseTotal;
}

/// Pure, testable query helpers over expense lists.
class ExpenseQueries {
  ExpenseQueries._();

  /// Sums the amounts of the given expenses (optionally filtered by type).
  static double sum(
    List<Expense> expenses, {
    ExpenseType? type,
  }) {
    var total = 0.0;
    for (final expense in expenses) {
      if (type != null && expense.type != type) continue;
      total += expense.amount;
    }
    return total;
  }

  /// Filters expenses falling inside [month] (first day of month window).
  static List<Expense> inMonth(List<Expense> expenses, DateTime month) {
    final start = DateTime(month.year, month.month, 1);
    final end = DateTime(month.year, month.month + 1, 1);
    return expenses
        .where((e) => !e.dateTime.isBefore(start) && e.dateTime.isBefore(end))
        .toList();
  }

  /// Filters expenses within an inclusive [start] / exclusive [end] window.
  static List<Expense> between(
    List<Expense> expenses, {
    required DateTime start,
    required DateTime end,
  }) {
    return expenses
        .where((e) => !e.dateTime.isBefore(start) && e.dateTime.isBefore(end))
        .toList();
  }

  /// Filters expenses that occurred on [day] (local calendar day).
  static List<Expense> onDay(List<Expense> expenses, DateTime day) {
    final start = DateTime(day.year, day.month, day.day);
    final end = start.add(const Duration(days: 1));
    return between(expenses, start: start, end: end);
  }

  /// Groups expenses by category and returns categoryId -> amount.
  static Map<String, double> byCategory(
    List<Expense> expenses, {
    ExpenseType type = ExpenseType.expense,
  }) {
    final result = <String, double>{};
    for (final expense in expenses) {
      if (expense.type != type) continue;
      final key = expense.categoryId ?? 'unassigned';
      result[key] = (result[key] ?? 0) + expense.amount;
    }
    return result;
  }

  /// Groups expenses by merchant (merchant name -> amount), sorted desc.
  static List<MapEntry<String, double>> byMerchant(
    List<Expense> expenses, {
    ExpenseType type = ExpenseType.expense,
    int limit = 5,
  }) {
    final result = <String, double>{};
    for (final expense in expenses) {
      if (expense.type != type) continue;
      final merchant = expense.merchant?.trim();
      if (merchant == null || merchant.isEmpty) continue;
      result[merchant] = (result[merchant] ?? 0) + expense.amount;
    }
    final entries = result.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries.take(limit).toList();
  }

  /// Builds the last [months] months of totals ending at [now].
  static List<MonthlyTotal> monthlySeries(
    List<Expense> expenses, {
    required DateTime now,
    int months = 6,
  }) {
    final result = <MonthlyTotal>[];
    for (var i = months - 1; i >= 0; i--) {
      final month = DateTime(now.year, now.month - i, 1);
      final inMonth = ExpenseQueries.inMonth(expenses, month);
      result.add(
        MonthlyTotal(
          month: month,
          total: sum(inMonth) - (inMonth
              .where((e) => e.type == ExpenseType.income)
              .fold(0.0, (s, e) => s + e.amount)),
          expenseTotal: sum(
            inMonth,
            type: ExpenseType.expense,
          ),
        ),
      );
    }
    return result;
  }

  /// Whether [expense] matches a loose search across all text fields.
  static bool matchesSearch(Expense expense, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return expense.merchant?.toLowerCase().contains(q) == true ||
        expense.note?.toLowerCase().contains(q) == true ||
        expense.paymentMethod.toLowerCase().contains(q) ||
        expense.currency.toLowerCase().contains(q) ||
        expense.amount.toString().contains(q.replaceAll(',', ''));
  }
}
