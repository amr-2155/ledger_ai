import 'package:hive_ce/hive.dart';

import '../../core/constants/app_constants.dart';
import '../../domain/entities/app_settings.dart';

/// Hive adapter for [AppSettings].
class AppSettingsAdapter extends TypeAdapter<AppSettings> {
  @override
  final int typeId = AppConstants.typeSettings;

  @override
  AppSettings read(BinaryReader reader) =>
      AppSettings.fromMap(Map<String, dynamic>.from(reader.read()));

  @override
  void write(BinaryWriter writer, AppSettings obj) => writer.write(obj.toMap());
}
