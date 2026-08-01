/// A monthly spending limit.
///
/// When [categoryId] is null the budget applies to overall spending for the
/// whole month. A budget with a [categoryId] limits spending in one category.
/// Budgets reset every month by default ([resetMonthly]).
///
/// Instances are immutable.
class Budget {
  const Budget({
    required this.id,
    this.categoryId,
    required this.amount,
    this.resetMonthly = true,
    this.startDate,
    this.endDate,
    this.note,
    required this.createdAt,
  });

  /// Unique identifier.
  final String id;

  /// When non-null, this budget only tracks the given category.
  final String? categoryId;

  /// The monthly spending limit.
  final double amount;

  /// Whether the budget resets every month (true) or is a one-off window.
  final bool resetMonthly;

  /// Optional start of the budget window.
  final DateTime? startDate;

  /// Optional end of the budget window.
  final DateTime? endDate;

  /// Optional note.
  final String? note;

  /// Creation timestamp.
  final DateTime createdAt;

  Budget copyWith({
    String? id,
    String? categoryId,
    bool clearCategoryId = false,
    double? amount,
    bool? resetMonthly,
    DateTime? startDate,
    bool clearStartDate = false,
    DateTime? endDate,
    bool clearEndDate = false,
    String? note,
    bool clearNote = false,
    DateTime? createdAt,
  }) {
    return Budget(
      id: id ?? this.id,
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      amount: amount ?? this.amount,
      resetMonthly: resetMonthly ?? this.resetMonthly,
      startDate: clearStartDate ? null : (startDate ?? this.startDate),
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      note: clearNote ? null : (note ?? this.note),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'categoryId': categoryId,
        'amount': amount,
        'resetMonthly': resetMonthly,
        'startDate': startDate?.millisecondsSinceEpoch,
        'endDate': endDate?.millisecondsSinceEpoch,
        'note': note,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  factory Budget.fromMap(Map<String, dynamic> map) {
    final start = map['startDate'] as num?;
    final end = map['endDate'] as num?;
    return Budget(
      id: map['id'] as String,
      categoryId: map['categoryId'] as String?,
      amount: (map['amount'] as num).toDouble(),
      resetMonthly: (map['resetMonthly'] as bool?) ?? true,
      startDate: start == null ? null : DateTime.fromMillisecondsSinceEpoch(start.toInt()),
      endDate: end == null ? null : DateTime.fromMillisecondsSinceEpoch(end.toInt()),
      note: map['note'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (map['createdAt'] as num?)?.toInt() ?? 0,
      ),
    );
  }

  @override
  bool operator ==(Object other) => identical(this, other) || other is Budget && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
