import 'package:hive_ce/hive.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/account.dart';
import '../../domain/repositories/account_repository.dart';
import '../database/app_database.dart';

/// Hive backed [AccountRepository].
class AccountRepositoryImpl implements AccountRepository {
  AccountRepositoryImpl(this._database);

  final AppDatabase _database;
  final Uuid _uuid = const Uuid();

  Box<Account> get _box => _database.accounts;

  @override
  Stream<List<Account>> watchAll() async* {
    yield getAll();
    yield* _box.watch().map((_) => getAll());
  }

  @override
  List<Account> getAll() {
    final accounts = _box.values.toList();
    accounts.sort((a, b) {
      final byArchive = (a.isArchived ? 1 : 0) - (b.isArchived ? 1 : 0);
      if (byArchive != 0) return byArchive;
      return a.createdAt.compareTo(b.createdAt);
    });
    return accounts;
  }

  @override
  List<Account> getActive() => getAll().where((account) => !account.isArchived).toList();

  @override
  Account? getById(String id) => _box.get(id);

  @override
  Future<Account> save(Account account) async {
    final normalized = account.id.isEmpty
        ? account.copyWith(id: _uuid.v4())
        : account;
    await _box.put(normalized.id, normalized);
    return normalized;
  }

  @override
  Future<void> delete(String id) => _box.delete(id);

  @override
  Future<void> seedDefaults() async {
    if (_box.isNotEmpty) return;
    await _box.put(
      'account_cash',
      Account(
        id: 'account_cash',
        name: 'Cash',
        iconKey: 'cash',
        colorValue: 0xFF66BB6A,
        startingBalance: 0,
        createdAt: DateTime.now(),
      ),
    );
  }
}
