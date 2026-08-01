import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../domain/entities/category.dart';
import '../../../domain/entities/expense.dart';
import '../../../domain/enums/payment_method.dart';

/// Preset date ranges for the expense filter.
enum FilterPeriod {
  all('filter.period.all'),
  today('filter.period.today'),
  thisWeek('filter.period.thisWeek'),
  thisMonth('filter.period.thisMonth'),
  last3Months('filter.period.last3Months'),
  thisYear('filter.period.thisYear');

  const FilterPeriod(this.key);

  final String key;
}

/// The complete set of user-selectable expense filters.
///
/// Immutable; the filter sheet builds new instances which the list screen
/// stores in its local state.
class ExpenseFilters {
  const ExpenseFilters({
    this.period = FilterPeriod.all,
    this.categoryId,
    this.paymentMethod,
    this.customStart,
    this.customEnd,
    this.minAmount,
    this.maxAmount,
  });

  final FilterPeriod period;
  final String? categoryId;
  final String? paymentMethod;

  /// Custom date range override (overrides [period] when both non-null).
  final DateTime? customStart;
  final DateTime? customEnd;

  final double? minAmount;
  final double? maxAmount;

  /// Whether any filter is active.
  bool get isActive =>
      period != FilterPeriod.all ||
      categoryId != null ||
      paymentMethod != null ||
      customStart != null ||
      customEnd != null ||
      minAmount != null ||
      maxAmount != null;

  /// Resolves the effective [start, end) window.
  (DateTime?, DateTime?) get _window {
    if (customStart != null || customEnd != null) {
      return (customStart, customEnd);
    }
    final now = DateTime.now();
    switch (period) {
      case FilterPeriod.today:
        final start = DateTime(now.year, now.month, now.day);
        return (start, start.add(const Duration(days: 1)));
      case FilterPeriod.thisWeek:
        final start = DateTime(now.year, now.month, now.day)
            .subtract(Duration(days: now.weekday - 1));
        return (start, start.add(const Duration(days: 7)));
      case FilterPeriod.thisMonth:
        final start = DateTime(now.year, now.month, 1);
        return (start, DateTime(now.year, now.month + 1, 1));
      case FilterPeriod.last3Months:
        final start = DateTime(now.year, now.month - 2, 1);
        return (start, DateTime(now.year, now.month + 1, 1));
      case FilterPeriod.thisYear:
        return (DateTime(now.year, 1, 1), DateTime(now.year + 1, 1, 1));
      case FilterPeriod.all:
        return (null, null);
    }
  }

  /// Whether [expense] passes every active filter.
  bool apply(Expense expense) {
    if (categoryId != null && expense.categoryId != categoryId) return false;
    if (paymentMethod != null &&
        expense.paymentMethod.toLowerCase() != paymentMethod!.toLowerCase()) {
      return false;
    }
    final (start, end) = _window;
    if (start != null && expense.dateTime.isBefore(start)) return false;
    if (end != null && !expense.dateTime.isBefore(end)) return false;
    if (minAmount != null && expense.amount < minAmount!) return false;
    if (maxAmount != null && expense.amount > maxAmount!) return false;
    return true;
  }

  /// A compact human readable summary of the active filters.
  String summary(String locale) {
    String t(String key) => AppStrings.t(key, locale);
    final parts = <String>[];
    if (period != FilterPeriod.all) parts.add(t(period.key));
    if (categoryId != null) parts.add(categoryId!);
    if (paymentMethod != null) parts.add(paymentMethod!);
    if (minAmount != null) parts.add('≥ $minAmount');
    if (maxAmount != null) parts.add('≤ $maxAmount');
    return parts.join(' · ');
  }

  ExpenseFilters copyWith({
    FilterPeriod? period,
    String? categoryId,
    bool clearCategoryId = false,
    String? paymentMethod,
    bool clearPaymentMethod = false,
    DateTime? customStart,
    bool clearCustomStart = false,
    DateTime? customEnd,
    bool clearCustomEnd = false,
    double? minAmount,
    bool clearMinAmount = false,
    double? maxAmount,
    bool clearMaxAmount = false,
  }) {
    return ExpenseFilters(
      period: period ?? this.period,
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      paymentMethod: clearPaymentMethod
          ? null
          : (paymentMethod ?? this.paymentMethod),
      customStart: clearCustomStart ? null : (customStart ?? this.customStart),
      customEnd: clearCustomEnd ? null : (customEnd ?? this.customEnd),
      minAmount: clearMinAmount ? null : (minAmount ?? this.minAmount),
      maxAmount: clearMaxAmount ? null : (maxAmount ?? this.maxAmount),
    );
  }
}

/// The bottom sheet that edits [ExpenseFilters].
class ExpenseFilterSheet extends StatefulWidget {
  const ExpenseFilterSheet({
    super.key,
    required this.categories,
    required this.current,
    required this.locale,
  });

  final List<Category> categories;
  final ExpenseFilters current;
  final String locale;

  @override
  State<ExpenseFilterSheet> createState() => _ExpenseFilterSheetState();
}

class _ExpenseFilterSheetState extends State<ExpenseFilterSheet> {
  late FilterPeriod _period;
  String? _categoryId;
  String? _paymentMethod;
  DateTime? _customStart;
  DateTime? _customEnd;
  final TextEditingController _minController = TextEditingController();
  final TextEditingController _maxController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final current = widget.current;
    _period = current.period;
    _categoryId = current.categoryId;
    _paymentMethod = current.paymentMethod;
    _customStart = current.customStart;
    _customEnd = current.customEnd;
    _minController.text = current.minAmount?.toString() ?? '';
    _maxController.text = current.maxAmount?.toString() ?? '';
  }

  @override
  void dispose() {
    _minController.dispose();
    _maxController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = widget.locale;
    String t(String key) => AppStrings.t(key, locale);

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              t('expenses.filters'),
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            _label(t('filter.dateRange')),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final period in FilterPeriod.values)
                  ChoiceChip(
                    label: Text(t(period.key)),
                    selected: _period == period,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _period = period),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(context, isStart: true),
                    icon: const Icon(Icons.event_outlined, size: 18),
                    label: Text(
                      _customStart == null
                          ? t('filter.from')
                          : '${_customStart!.day}/${_customStart!.month}/${_customStart!.year}',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(context, isStart: false),
                    icon: const Icon(Icons.event_outlined, size: 18),
                    label: Text(
                      _customEnd == null
                          ? t('filter.to')
                          : '${_customEnd!.day}/${_customEnd!.month}/${_customEnd!.year}',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _label(t('filter.category')),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: Text(t('filter.any')),
                  selected: _categoryId == null,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _categoryId = null),
                ),
                for (final category in widget.categories)
                  ChoiceChip(
                    avatar: Icon(
                      Icons.category_outlined,
                      size: 16,
                      color: Color(category.colorValue),
                    ),
                    label: Text(category.name),
                    selected: _categoryId == category.id,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _categoryId = category.id),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            _label(t('filter.payment')),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: Text(t('filter.any')),
                  selected: _paymentMethod == null,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _paymentMethod = null),
                ),
                for (final method in PaymentMethod.values)
                  ChoiceChip(
                    label: Text(method.label),
                    selected: _paymentMethod == method.label,
                    showCheckmark: false,
                    onSelected: (_) =>
                        setState(() => _paymentMethod = method.label),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            _label(t('filter.amountRange')),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _minController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: t('filter.minAmount'),
                      prefixIcon: const Icon(Icons.arrow_upward, size: 18),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _maxController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: t('filter.maxAmount'),
                      prefixIcon: const Icon(Icons.arrow_downward, size: 18),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _apply,
                child: Text(t('filter.apply')),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: Theme.of(context)
            .textTheme
            .titleSmall
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }

  Future<void> _pickDate(BuildContext context, {required bool isStart}) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: (isStart ? _customStart : _customEnd) ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _customStart = picked;
        _period = FilterPeriod.all;
      } else {
        _customEnd = picked.add(const Duration(days: 1));
        _period = FilterPeriod.all;
      }
    });
  }

  void _apply() {
    Navigator.of(context).pop(
      ExpenseFilters(
        period: _period,
        categoryId: _categoryId,
        paymentMethod: _paymentMethod,
        customStart: _customStart,
        customEnd: _customEnd,
        minAmount: double.tryParse(_minController.text),
        maxAmount: double.tryParse(_maxController.text),
      ),
    );
  }
}
