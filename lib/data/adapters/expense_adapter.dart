import 'package:hive_ce/hive.dart';

import '../../core/constants/app_constants.dart';
import '../../domain/entities/expense.dart';

/// Hive adapter for [Expense].
class ExpenseAdapter extends TypeAdapter<Expense> {
  @override
  final int typeId = AppConstants.typeExpense;

  @override
  Expense read(BinaryReader reader) =>
      Expense.fromMap(Map<String, dynamic>.from(reader.read()));

  @override
  void write(BinaryWriter writer, Expense obj) => writer.write(obj.toMap());
}
