/// A wallet or account that money moves through.
///
/// Each expense can optionally reference an account. Accounts carry a
/// [startingBalance] and an optional per-account [currency] so the app works
/// across multiple wallets (cash, bank cards, e-wallets).
///
/// Instances are immutable.
class Account {
  const Account({
    required this.id,
    required this.name,
    this.iconKey = 'wallet',
    this.colorValue = 0xFF6750A4,
    this.startingBalance = 0,
    this.currency,
    this.isArchived = false,
    required this.createdAt,
  });

  /// Unique identifier.
  final String id;

  /// Display name, e.g. "Vodafone Cash".
  final String name;

  /// Icon registry key resolved to an `IconData` in the presentation layer.
  final String iconKey;

  /// ARGB color used for the account chip.
  final int colorValue;

  /// Opening balance before the first tracked expense.
  final double startingBalance;

  /// ISO currency code; when null the app default currency is used.
  final String? currency;

  /// Archived accounts are hidden from pickers but keep their history.
  final bool isArchived;

  /// Creation timestamp.
  final DateTime createdAt;

  Account copyWith({
    String? id,
    String? name,
    String? iconKey,
    int? colorValue,
    double? startingBalance,
    String? currency,
    bool? isArchived,
    DateTime? createdAt,
  }) {
    return Account(
      id: id ?? this.id,
      name: name ?? this.name,
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
      startingBalance: startingBalance ?? this.startingBalance,
      currency: currency ?? this.currency,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'iconKey': iconKey,
        'colorValue': colorValue,
        'startingBalance': startingBalance,
        'currency': currency,
        'isArchived': isArchived,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  factory Account.fromMap(Map<String, dynamic> map) {
    return Account(
      id: map['id'] as String,
      name: map['name'] as String,
      iconKey: (map['iconKey'] as String?) ?? 'wallet',
      colorValue: (map['colorValue'] as num?)?.toInt() ?? 0xFF6750A4,
      startingBalance: (map['startingBalance'] as num?)?.toDouble() ?? 0,
      currency: map['currency'] as String?,
      isArchived: (map['isArchived'] as bool?) ?? false,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (map['createdAt'] as num?)?.toInt() ?? 0,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Account &&
          other.id == id &&
          other.name == name &&
          other.isArchived == isArchived;

  @override
  int get hashCode => Object.hash(id, name, isArchived);
}
