import 'package:hive_ce/hive.dart';

import '../../core/constants/app_constants.dart';
import '../../domain/entities/budget.dart';

/// Hive adapter for [Budget].
class BudgetAdapter extends TypeAdapter<Budget> {
  @override
  final int typeId = AppConstants.typeBudget;

  @override
  Budget read(BinaryReader reader) =>
      Budget.fromMap(Map<String, dynamic>.from(reader.read()));

  @override
  void write(BinaryWriter writer, Budget obj) => writer.write(obj.toMap());
}
