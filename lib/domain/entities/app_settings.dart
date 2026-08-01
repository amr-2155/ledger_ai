import '../enums/theme_mode_preference.dart';

/// The persisted user preferences for the whole app.
///
/// This is a single value object stored under one Hive key. Every field has a
/// safe default so the app boots without configuration.
///
/// Instances are immutable; edits use [copyWith].
class AppSettings {
  const AppSettings({
    this.currency = 'EGP',
    this.locale = 'en',
    this.themeMode = ThemeModePreference.system,
    this.useDynamicColor = true,
    this.geminiApiKey,
    this.geminiModel = 'gemini-2.0-flash',
    this.defaultAccountId,
    this.defaultPaymentMethod = 'Cash',
    this.onboardingCompleted = false,
  });

  /// Default currency code used for new expenses and formatting.
  final String currency;

  /// Language code, e.g. 'en' or 'ar'.
  final String locale;

  /// Preferred color scheme.
  final ThemeModePreference themeMode;

  /// Whether to use the device's Material You dynamic color palette.
  final bool useDynamicColor;

  /// Gemini API key. Empty until the user adds one in Settings.
  final String? geminiApiKey;

  /// Gemini model identifier used by the AI expense parser.
  final String geminiModel;

  /// Pre-selected account for new expenses.
  final String? defaultAccountId;

  /// Pre-selected payment method for new expenses.
  final String defaultPaymentMethod;

  /// Whether the user completed the first-run onboarding.
  final bool onboardingCompleted;

  /// Whether the AI features are usable (an API key is configured).
  bool get hasGeminiKey => geminiApiKey != null && geminiApiKey!.trim().isNotEmpty;

  AppSettings copyWith({
    String? currency,
    String? locale,
    ThemeModePreference? themeMode,
    bool? useDynamicColor,
    String? geminiApiKey,
    bool clearGeminiApiKey = false,
    String? geminiModel,
    String? defaultAccountId,
    bool clearDefaultAccountId = false,
    String? defaultPaymentMethod,
    bool? onboardingCompleted,
  }) {
    return AppSettings(
      currency: currency ?? this.currency,
      locale: locale ?? this.locale,
      themeMode: themeMode ?? this.themeMode,
      useDynamicColor: useDynamicColor ?? this.useDynamicColor,
      geminiApiKey: clearGeminiApiKey
          ? null
          : (geminiApiKey ?? this.geminiApiKey),
      geminiModel: geminiModel ?? this.geminiModel,
      defaultAccountId: clearDefaultAccountId
          ? null
          : (defaultAccountId ?? this.defaultAccountId),
      defaultPaymentMethod: defaultPaymentMethod ?? this.defaultPaymentMethod,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    );
  }

  Map<String, dynamic> toMap() => {
        'currency': currency,
        'locale': locale,
        'themeMode': themeMode.name,
        'useDynamicColor': useDynamicColor,
        'geminiApiKey': geminiApiKey,
        'geminiModel': geminiModel,
        'defaultAccountId': defaultAccountId,
        'defaultPaymentMethod': defaultPaymentMethod,
        'onboardingCompleted': onboardingCompleted,
      };

  factory AppSettings.fromMap(Map<String, dynamic> map) {
    return AppSettings(
      currency: (map['currency'] as String?) ?? 'EGP',
      locale: (map['locale'] as String?) ?? 'en',
      themeMode: ThemeModePreference.resolve(map['themeMode'] as String?),
      useDynamicColor: (map['useDynamicColor'] as bool?) ?? true,
      geminiApiKey: map['geminiApiKey'] as String?,
      geminiModel: (map['geminiModel'] as String?) ?? 'gemini-2.0-flash',
      defaultAccountId: map['defaultAccountId'] as String?,
      defaultPaymentMethod: (map['defaultPaymentMethod'] as String?) ?? 'Cash',
      onboardingCompleted: (map['onboardingCompleted'] as bool?) ?? false,
    );
  }

  @override
  bool operator ==(Object other) => identical(this, other) || other is AppSettings && other.locale == locale;

  @override
  int get hashCode => locale.hashCode;
}
