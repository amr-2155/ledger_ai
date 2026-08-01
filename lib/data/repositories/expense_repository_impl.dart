import 'package:hive_ce/hive.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/expense.dart';
import '../../domain/repositories/expense_repository.dart';
import '../database/app_database.dart';

/// Hive backed [ExpenseRepository].
class ExpenseRepositoryImpl implements ExpenseRepository {
  ExpenseRepositoryImpl(this._database);

  final AppDatabase _database;
  final Uuid _uuid = const Uuid();

  Box<Expense> get _box => _database.expenses;

  @override
  Stream<List<Expense>> watchAll() async* {
    yield getAll();
    yield* _box.watch().map((_) => getAll());
  }

  @override
  List<Expense> getAll() {
    final expenses = _box.values.toList();
    expenses.sort((a, b) {
      final byDate = b.dateTime.compareTo(a.dateTime);
      if (byDate != 0) return byDate;
      return b.createdAt.compareTo(a.createdAt);
    });
    return expenses;
  }

  @override
  Future<Expense> save(Expense expense) async {
    final now = DateTime.now();
    final isNew = expense.id.isEmpty;
    final normalized = isNew
        ? Expense(
            id: _uuid.v4(),
            amount: expense.amount,
            currency: expense.currency,
            type: expense.type,
            categoryId: expense.categoryId,
            accountId: expense.accountId,
            paymentMethod: expense.paymentMethod,
            merchant: expense.merchant,
            note: expense.note,
            dateTime: expense.dateTime,
            recurrence: expense.recurrence,
            createdAt: expense.createdAt,
            updatedAt: now,
          )
        : expense.copyWith(updatedAt: now);
    await _box.put(normalized.id, normalized);
    return normalized;
  }

  @override
  Future<void> delete(String id) => _box.delete(id);

  @override
  Future<void> deleteMany(Iterable<String> ids) => _box.deleteAll(ids);

  @override
  Future<void> clearAll() => _box.clear();
}
