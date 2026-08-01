import 'package:hive_ce/hive.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/default_categories.dart';
import '../../domain/entities/category.dart';
import '../../domain/repositories/category_repository.dart';
import '../database/app_database.dart';

/// Hive backed [CategoryRepository].
class CategoryRepositoryImpl implements CategoryRepository {
  CategoryRepositoryImpl(this._database);

  final AppDatabase _database;
  final Uuid _uuid = const Uuid();

  Box<Category> get _box => _database.categories;

  @override
  Stream<List<Category>> watchAll() async* {
    yield getAll();
    yield* _box.watch().map((_) => getAll());
  }

  @override
  List<Category> getAll() {
    final categories = _box.values.toList();
    categories.sort((a, b) {
      final byOrder = a.sortOrder.compareTo(b.sortOrder);
      if (byOrder != 0) return byOrder;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return categories;
  }

  @override
  Category? getById(String id) => _box.get(id);

  @override
  Future<Category> save(Category category) async {
    final normalized = category.id.isEmpty
        ? category.copyWith(id: _uuid.v4())
        : category;
    await _box.put(normalized.id, normalized);
    return normalized;
  }

  @override
  Future<void> delete(String id) async {
    final existing = _box.get(id);
    if (existing != null && existing.isDefault) return;
    await _box.delete(id);
  }

  @override
  Future<void> seedDefaults() async {
    if (_box.isNotEmpty) return;
    final now = DateTime.now();
    for (final category in DefaultCategories.build(now: now)) {
      await _box.put(category.id, category);
    }
  }
}
