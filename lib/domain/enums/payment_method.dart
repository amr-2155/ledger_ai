/// The list of supported payment methods.
///
/// The canonical set is shared with the AI parser prompt so that the Gemini
/// model returns values that map directly onto this enumeration.
enum PaymentMethod {
  cash('Cash'),
  visa('Visa'),
  mastercard('Mastercard'),
  debitCard('Debit Card'),
  creditCard('Credit Card'),
  applePay('Apple Pay'),
  googlePay('Google Pay'),
  bankTransfer('Bank Transfer'),
  vodafoneCash('Vodafone Cash'),
  wallet('Wallet');

  const PaymentMethod(this.label);

  /// Human readable label used across the UI and in exported files.
  final String label;

  /// The unique machine readable name used for serialization.
  String get storageName => name;

  /// All labels in declaration order (used by pickers).
  static List<String> get labels => values.map((method) => method.label).toList();

  /// Resolves a free-form label back to a known method.
  ///
  /// Matching is case insensitive and trims surrounding whitespace.
  static PaymentMethod? fromLabel(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    for (final method in values) {
      if (method.label.toLowerCase() == value.trim().toLowerCase()) {
        return method;
      }
    }
    return null;
  }

  /// Resolves a serialized enum name back to a known method.
  static PaymentMethod? fromName(String? value) {
    if (value == null) return null;
    for (final method in values) {
      if (method.name == value) return method;
    }
    return null;
  }

  /// The fallback method used when a value can not be resolved.
  static PaymentMethod get fallback => cash;
}
