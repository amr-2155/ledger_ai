import 'package:hive_ce/hive.dart';

import '../../core/constants/app_constants.dart';
import '../../domain/entities/account.dart';

/// Hive adapter for [Account].
class AccountAdapter extends TypeAdapter<Account> {
  @override
  final int typeId = AppConstants.typeAccount;

  @override
  Account read(BinaryReader reader) =>
      Account.fromMap(Map<String, dynamic>.from(reader.read()));

  @override
  void write(BinaryWriter writer, Account obj) => writer.write(obj.toMap());
}
