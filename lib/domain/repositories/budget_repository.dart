import '../entities/budget.dart';

/// Contract for persisting and querying [Budget] records.
abstract interface class BudgetRepository {
  /// Emits all budgets whenever the store changes.
  Stream<List<Budget>> watchAll();

  /// Returns all budgets.
  List<Budget> getAll();

  /// Looks up a budget by id, or null when absent.
  Budget? getById(String id);

  /// Inserts or updates a budget.
  Future<Budget> save(Budget budget);

  /// Deletes a budget by id.
  Future<void> delete(String id);
}
