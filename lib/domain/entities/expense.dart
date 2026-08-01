import '../enums/expense_type.dart';
import '../enums/recurrence.dart';

/// A single money movement recorded by the user.
///
/// Every transaction knows its [amount], [currency], [type] (expense or
/// income), and may reference a [categoryId], [accountId] and merchant.
/// The free-form [paymentMethod] keeps the app compatible with methods that
/// are not part of the curated [Recurrence] list.
///
/// Instances are immutable; editing produces a new instance via [copyWith].
class Expense {
  const Expense({
    required this.id,
    required this.amount,
    required this.currency,
    this.type = ExpenseType.expense,
    this.categoryId,
    this.accountId,
    this.paymentMethod = 'Cash',
    this.merchant,
    this.note,
    required this.dateTime,
    this.recurrence = Recurrence.none,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Unique identifier.
  final String id;

  /// Positive transaction amount.
  final double amount;

  /// ISO currency code, e.g. "EGP".
  final String currency;

  /// Whether this movement is an expense or an income.
  final ExpenseType type;

  /// Reference to a [Category] id, may be null until a category is chosen.
  final String? categoryId;

  /// Reference to an [Account] id, may be null.
  final String? accountId;

  /// Free-form payment method label.
  final String paymentMethod;

  /// Merchant / store name when known.
  final String? merchant;

  /// Optional free text note.
  final String? note;

  /// The moment the transaction happened.
  final DateTime dateTime;

  /// Optional repeat schedule.
  final Recurrence recurrence;

  /// Local creation timestamp.
  final DateTime createdAt;

  /// Local last-modification timestamp.
  final DateTime updatedAt;

  Expense copyWith({
    String? id,
    double? amount,
    String? currency,
    ExpenseType? type,
    String? categoryId,
    bool clearCategoryId = false,
    String? accountId,
    bool clearAccountId = false,
    String? paymentMethod,
    String? merchant,
    bool clearMerchant = false,
    String? note,
    bool clearNote = false,
    DateTime? dateTime,
    Recurrence? recurrence,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Expense(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      type: type ?? this.type,
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      accountId: clearAccountId ? null : (accountId ?? this.accountId),
      paymentMethod: paymentMethod ?? this.paymentMethod,
      merchant: clearMerchant ? null : (merchant ?? this.merchant),
      note: clearNote ? null : (note ?? this.note),
      dateTime: dateTime ?? this.dateTime,
      recurrence: recurrence ?? this.recurrence,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'amount': amount,
        'currency': currency,
        'type': type.name,
        'categoryId': categoryId,
        'accountId': accountId,
        'paymentMethod': paymentMethod,
        'merchant': merchant,
        'note': note,
        'dateTime': dateTime.millisecondsSinceEpoch,
        'recurrence': recurrence.name,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'updatedAt': updatedAt.millisecondsSinceEpoch,
      };

  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: map['id'] as String,
      amount: (map['amount'] as num).toDouble(),
      currency: (map['currency'] as String?) ?? 'USD',
      type: ExpenseType.fromName(map['type'] as String?),
      categoryId: map['categoryId'] as String?,
      accountId: map['accountId'] as String?,
      paymentMethod: (map['paymentMethod'] as String?) ?? 'Cash',
      merchant: map['merchant'] as String?,
      note: map['note'] as String?,
      dateTime: DateTime.fromMillisecondsSinceEpoch(
        (map['dateTime'] as num).toInt(),
      ),
      recurrence: Recurrence.resolve(map['recurrence'] as String?),
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (map['createdAt'] as num?)?.toInt() ?? 0,
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        (map['updatedAt'] as num?)?.toInt() ?? 0,
      ),
    );
  }

  @override
  bool operator ==(Object other) => identical(this, other) || other is Expense && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
