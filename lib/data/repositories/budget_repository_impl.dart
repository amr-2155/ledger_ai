import 'package:hive_ce/hive.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/budget.dart';
import '../../domain/repositories/budget_repository.dart';
import '../database/app_database.dart';

/// Hive backed [BudgetRepository].
class BudgetRepositoryImpl implements BudgetRepository {
  BudgetRepositoryImpl(this._database);

  final AppDatabase _database;
  final Uuid _uuid = const Uuid();

  Box<Budget> get _box => _database.budgets;

  @override
  Stream<List<Budget>> watchAll() async* {
    yield getAll();
    yield* _box.watch().map((_) => getAll());
  }

  @override
  List<Budget> getAll() {
    final budgets = _box.values.toList();
    budgets.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return budgets;
  }

  @override
  Budget? getById(String id) => _box.get(id);

  @override
  Future<Budget> save(Budget budget) async {
    final normalized = budget.id.isEmpty
        ? budget.copyWith(id: _uuid.v4())
        : budget;
    await _box.put(normalized.id, normalized);
    return normalized;
  }

  @override
  Future<void> delete(String id) => _box.delete(id);
}
