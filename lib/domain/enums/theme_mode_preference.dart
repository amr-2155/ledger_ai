/// The theme mode preference stored in the app settings.
///
/// Mirror of Flutter's `ThemeMode` kept in the domain layer so the settings
/// entity stays free of UI framework dependencies.
enum ThemeModePreference {
  system('System'),
  light('Light'),
  dark('Dark');

  const ThemeModePreference(this.label);

  /// Human readable label.
  final String label;

  /// Resolves a label or name back to an enum value.
  static ThemeModePreference resolve(String? value) {
    if (value == null) return ThemeModePreference.system;
    for (final preference in values) {
      if (preference.name == value ||
          preference.label.toLowerCase() == value.toLowerCase()) {
        return preference;
      }
    }
    return ThemeModePreference.system;
  }
}
