import '../enums/expense_type.dart';
import 'expense.dart';

/// The structured result of parsing a natural language expense with Gemini.
///
/// All fields are nullable because the model is instructed to infer every
/// field but may still return empty strings for some of them. The
/// [convertToExpense] method turns a fully validated parse into a draft
/// [Expense] ready to be edited on the confirmation screen.
class AiParsedExpense {
  const AiParsedExpense({
    this.amount,
    this.currency,
    this.description,
    this.category,
    this.payment,
    this.merchant,
    this.date,
    this.notes,
    this.confidence = 0,
  });

  /// The extracted numeric amount.
  final double? amount;

  /// ISO currency code, e.g. "EGP".
  final String? currency;

  /// Short description, e.g. "Dinner".
  final String? description;

  /// Category name, e.g. "Food".
  final String? category;

  /// Payment method label, e.g. "Mastercard".
  final String? payment;

  /// Merchant name when present in the input.
  final String? merchant;

  /// Natural date value: "today", "yesterday" or an ISO date string.
  final String? date;

  /// Free-form notes.
  final String? notes;

  /// A 0..1 heuristic confidence derived from how many fields were resolved.
  final double confidence;

  /// Whether the most important field (the amount) is present.
  bool get hasAmount => amount != null && amount! > 0;

  /// Whether the parse filled every required field.
  bool get isComplete =>
      hasAmount &&
      (category?.trim().isNotEmpty ?? false) &&
      (description?.trim().isNotEmpty ?? false);

  /// The list of field names that could not be resolved.
  List<String> missingFields() {
    final missing = <String>[];
    if (!hasAmount) missing.add('amount');
    if (currency == null || currency!.trim().isEmpty) missing.add('currency');
    if (description == null || description!.trim().isEmpty) {
      missing.add('description');
    }
    if (category == null || category!.trim().isEmpty) missing.add('category');
    if (payment == null || payment!.trim().isEmpty) missing.add('payment');
    return missing;
  }

  /// Maps the parsed values onto a new draft [Expense].
  ///
  /// [resolvedCategoryId] and [resolvedDate] must be provided by the caller
  /// after category matching and date normalization have run.
  Expense convertToExpense({
    required String? resolvedCategoryId,
    required DateTime resolvedDate,
    String? accountId,
    ExpenseType type = ExpenseType.expense,
    String defaultCurrency = 'EGP',
    String defaultPayment = 'Cash',
  }) {
    final now = DateTime.now();
    final effectiveCurrency = (currency?.trim().isNotEmpty ?? false)
        ? currency!.trim().toUpperCase()
        : defaultCurrency;
    final effectivePayment =
        (payment?.trim().isNotEmpty ?? false) ? payment!.trim() : defaultPayment;
    return Expense(
      id: '',
      amount: amount ?? 0,
      currency: effectiveCurrency,
      type: type,
      categoryId: resolvedCategoryId,
      accountId: accountId,
      paymentMethod: effectivePayment,
      merchant: merchant?.trim().isEmpty == true ? null : merchant!.trim(),
      note: notes?.trim().isEmpty == true ? null : notes!.trim(),
      dateTime: resolvedDate,
      createdAt: now,
      updatedAt: now,
    );
  }

  /// Parses the raw JSON map returned by the Gemini model.
  ///
  /// Values are validated and coerced to safe types; malformed or missing
  /// fields simply become null.
  factory AiParsedExpense.fromJson(Map<String, dynamic> json) {
    final amount = json['amount'];
    double? parsedAmount;
    if (amount is num) {
      parsedAmount = amount.toDouble();
    } else if (amount is String) {
      parsedAmount = double.tryParse(amount.replaceAll(',', '').trim());
    }

    String? cleanString(Object? value) {
      if (value == null) return null;
      final text = value.toString().trim();
      return text.isEmpty ? null : text;
    }

    var resolved = 0;
    if (parsedAmount != null) resolved++;
    if (cleanString(json['category']) != null) resolved++;
    if (cleanString(json['description']) != null) resolved++;
    if (cleanString(json['currency']) != null) resolved++;
    if (cleanString(json['payment']) != null) resolved++;
    if (cleanString(json['merchant']) != null) resolved++;
    if (cleanString(json['date']) != null) resolved++;
    if (cleanString(json['notes']) != null) resolved++;

    return AiParsedExpense(
      amount: parsedAmount,
      currency: cleanString(json['currency'])?.toUpperCase(),
      description: cleanString(json['description']),
      category: cleanString(json['category']),
      payment: cleanString(json['payment']),
      merchant: cleanString(json['merchant']),
      date: cleanString(json['date']),
      notes: cleanString(json['notes']),
      confidence: (resolved / 8).clamp(0, 1),
    );
  }
}
