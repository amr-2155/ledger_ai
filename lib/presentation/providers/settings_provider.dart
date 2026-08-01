import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/enums/theme_mode_preference.dart';
import '../../domain/repositories/settings_repository.dart';
import 'app_providers.dart';

/// The reactive settings state.
///
/// Reads the persisted value on first access and exposes mutation helpers
/// that persist and immediately update the in-memory state so the whole UI
/// (including the theme) reacts instantly.
class SettingsNotifier extends Notifier<AppSettings> {
  SettingsRepository get _repository => ref.read(settingsRepositoryProvider);

  @override
  AppSettings build() => _repository.get();

  /// Persists [settings] and updates the state.
  Future<AppSettings> save(AppSettings settings) async {
    final saved = await _repository.save(settings);
    state = saved;
    return saved;
  }

  /// Applies a transform to the current settings and persists it.
  Future<void> update(AppSettings Function(AppSettings current) transform) =>
      save(transform(state));

  /// Sets the Gemini API key.
  Future<void> setGeminiApiKey(String key) => update(
        (current) => current.copyWith(geminiApiKey: key.trim()),
      );

  /// Clears the Gemini API key.
  Future<void> clearGeminiApiKey() =>
      update((current) => current.copyWith(geminiApiKey: null, clearGeminiApiKey: true));

  /// Sets the default currency.
  Future<void> setCurrency(String code) =>
      update((current) => current.copyWith(currency: code));

  /// Sets the UI language.
  Future<void> setLocale(String code) =>
      update((current) => current.copyWith(locale: code));

  /// Sets the theme preference.
  Future<void> setThemeMode(ThemeModePreference mode) =>
      update((current) => current.copyWith(themeMode: mode));

  /// Toggles dynamic color support.
  Future<void> setDynamicColor(bool enabled) =>
      update((current) => current.copyWith(useDynamicColor: enabled));

  /// Marks onboarding as completed.
  Future<void> completeOnboarding() =>
      update((current) => current.copyWith(onboardingCompleted: true));

  /// The default Gemini model name.
  static String get defaultModel => AppConstants.defaultGeminiModel;
}

final settingsProvider =
    NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);
