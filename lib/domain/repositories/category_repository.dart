import '../entities/category.dart';

/// Contract for persisting and querying [Category] records.
abstract interface class CategoryRepository {
  /// Emits the full list of categories whenever the store changes.
  Stream<List<Category>> watchAll();

  /// Returns all categories sorted by [Category.sortOrder].
  List<Category> getAll();

  /// Looks up a category by id, or null when absent.
  Category? getById(String id);

  /// Inserts or updates a category.
  Future<Category> save(Category category);

  /// Deletes a category. Default categories can not be deleted.
  Future<void> delete(String id);

  /// Restores the default category set (used on onboarding / restore).
  Future<void> seedDefaults();
}
