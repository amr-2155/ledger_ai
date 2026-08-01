/// The type of a money movement.
///
/// An [expense] reduces a balance (money spent) while an [income]
/// increases it (money received, e.g. salary or investment return).
enum ExpenseType {
  expense('Expense'),
  income('Income');

  const ExpenseType(this.label);

  /// Human readable label used across the UI.
  final String label;

  /// Resolves a stored label back to an enum value.
  ///
  /// Returns [expense] when [value] is null or unknown, keeping serialized
  /// data forward compatible.
  static ExpenseType fromLabel(String? value) {
    if (value == null) return ExpenseType.expense;
    return ExpenseType.values.firstWhere(
      (type) => type.label.toLowerCase() == value.toLowerCase(),
      orElse: () => ExpenseType.expense,
    );
  }

  /// Resolves a serialized enum name back to an enum value.
  static ExpenseType fromName(String? value) {
    if (value == null) return ExpenseType.expense;
    return ExpenseType.values.firstWhere(
      (type) => type.name == value,
      orElse: () => ExpenseType.expense,
    );
  }
}
