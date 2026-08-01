import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/account.dart';
import '../../domain/entities/budget.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/expense.dart';
import 'app_providers.dart';

/// Reactive streams of every persisted collection.
final expenseListProvider = StreamProvider<List<Expense>>(
  (ref) => ref.watch(expenseRepositoryProvider).watchAll(),
);

final categoryListProvider = StreamProvider<List<Category>>(
  (ref) => ref.watch(categoryRepositoryProvider).watchAll(),
);

final accountListProvider = StreamProvider<List<Account>>(
  (ref) => ref.watch(accountRepositoryProvider).watchAll(),
);

final budgetListProvider = StreamProvider<List<Budget>>(
  (ref) => ref.watch(budgetRepositoryProvider).watchAll(),
);

/// Snapshot helpers for imperative code (forms, pickers).
final categoriesNowProvider = Provider<List<Category>>(
  (ref) => ref.read(categoryRepositoryProvider).getAll(),
);

final accountsNowProvider = Provider<List<Account>>(
  (ref) => ref.read(accountRepositoryProvider).getActive(),
);

/// Looks up a category by id; needs [categoryListProvider] to be watched.
final categoryByIdProvider =
    Provider.family<Category?, String>((ref, id) {
  final categories = ref.watch(categoryListProvider).valueOrNull;
  if (categories == null) return null;
  for (final category in categories) {
    if (category.id == id) return category;
  }
  return null;
});

/// Looks up an account by id; needs [accountListProvider] to be watched.
final accountByIdProvider = Provider.family<Account?, String>((ref, id) {
  final accounts = ref.watch(accountListProvider).valueOrNull;
  if (accounts == null) return null;
  for (final account in accounts) {
    if (account.id == id) return account;
  }
  return null;
});
