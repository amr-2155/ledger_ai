import 'package:hive_ce/hive.dart';

import '../../core/constants/app_constants.dart';
import '../../domain/entities/category.dart';

/// Hive adapter for [Category].
///
/// Serializes through [Category.toMap] so the binary format stays stable
/// across model evolution.
class CategoryAdapter extends TypeAdapter<Category> {
  @override
  final int typeId = AppConstants.typeCategory;

  @override
  Category read(BinaryReader reader) =>
      Category.fromMap(Map<String, dynamic>.from(reader.read()));

  @override
  void write(BinaryWriter writer, Category obj) => writer.write(obj.toMap());
}
