import '../entities/account.dart';

/// Contract for persisting and querying [Account] records.
abstract interface class AccountRepository {
  /// Emits all accounts (including archived) whenever the store changes.
  Stream<List<Account>> watchAll();

  /// Returns all accounts sorted by creation date.
  List<Account> getAll();

  /// Returns non-archived accounts only.
  List<Account> getActive();

  /// Looks up an account by id, or null when absent.
  Account? getById(String id);

  /// Inserts or updates an account.
  Future<Account> save(Account account);

  /// Deletes an account by id.
  Future<void> delete(String id);

  /// Seeds a default "Cash" account on first run.
  Future<void> seedDefaults();
}
