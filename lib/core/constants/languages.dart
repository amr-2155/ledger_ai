/// A supported UI language.
class LanguageInfo {
  const LanguageInfo(this.code, this.name, this.nativeName);

  /// Language code, e.g. 'en' or 'ar'.
  final String code;

  /// English name.
  final String name;

  /// Native name for the language picker.
  final String nativeName;
}

/// The catalogue of UI languages.
class Languages {
  Languages._();

  static const List<LanguageInfo> all = [
    LanguageInfo('en', 'English', 'English'),
    LanguageInfo('ar', 'Arabic', 'العربية'),
  ];

  /// Looks up a language by code; falls back to English.
  static LanguageInfo byCode(String? code) {
    for (final language in all) {
      if (language.code == code) return language;
    }
    return all.first;
  }
}
