/// How often a [Expense] repeats.
///
/// Stored on every expense so that frequently paid bills (rent, utilities,
/// subscriptions) can be grouped and surfaced in the UI.
enum Recurrence {
  none('None'),
  daily('Daily'),
  weekly('Weekly'),
  monthly('Monthly'),
  yearly('Yearly');

  const Recurrence(this.label);

  /// Human readable label.
  final String label;

  /// Resolves a label or name back to an enum value.
  static Recurrence resolve(String? value) {
    if (value == null) return Recurrence.none;
    for (final recurrence in values) {
      if (recurrence.name == value ||
          recurrence.label.toLowerCase() == value.toLowerCase()) {
        return recurrence;
      }
    }
    return Recurrence.none;
  }
}
