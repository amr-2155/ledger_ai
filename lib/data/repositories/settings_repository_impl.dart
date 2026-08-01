import 'package:hive_ce/hive.dart';

import '../../domain/entities/app_settings.dart';
import '../../domain/repositories/settings_repository.dart';
import '../database/app_database.dart';

/// Hive backed [SettingsRepository].
///
/// Settings are stored as a single value under a fixed key so reads are
/// always atomic and cheap.
class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl(this._database);

  static const String _key = 'current';

  final AppDatabase _database;

  Box<AppSettings> get _box => _database.settings;

  @override
  Stream<AppSettings> watch() async* {
    yield get();
    yield* _box.watch(key: _key).map(
          (event) => event.value ?? _box.get(_key) ?? const AppSettings(),
        );
  }

  @override
  AppSettings get() => _box.get(_key) ?? const AppSettings();

  @override
  Future<AppSettings> save(AppSettings settings) async {
    await _box.put(_key, settings);
    return settings;
  }
}
