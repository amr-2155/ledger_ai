import '../entities/expense.dart';

/// Contract for persisting and querying [Expense] records.
///
/// Implementations are reactive: [watchAll] emits a fresh list whenever the
/// underlying store changes so the UI stays in sync without manual refresh.
abstract interface class ExpenseRepository {
  /// Emits the full list of expenses whenever the store changes.
  Stream<List<Expense>> watchAll();

  /// Returns the full list of expenses (sorted by date descending).
  List<Expense> getAll();

  /// Inserts a new expense or updates an existing one (matched by id).
  Future<Expense> save(Expense expense);

  /// Deletes a single expense by id.
  Future<void> delete(String id);

  /// Deletes many expenses by id.
  Future<void> deleteMany(Iterable<String> ids);

  /// Removes every expense from the store.
  Future<void> clearAll();
}
