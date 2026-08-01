import '../entities/app_settings.dart';

/// Contract for persisting the single [AppSettings] value object.
abstract interface class SettingsRepository {
  /// Emits the current settings whenever they change.
  Stream<AppSettings> watch();

  /// Returns the current settings.
  AppSettings get();

  /// Persists the given settings and emits them on [watch].
  Future<AppSettings> save(AppSettings settings);
}
