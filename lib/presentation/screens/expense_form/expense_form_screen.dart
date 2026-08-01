import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/constants/currencies.dart';
import '../../../core/errors/app_exceptions.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../domain/entities/ai_parsed_expense.dart';
import '../../../domain/entities/expense.dart';
import '../../../domain/enums/expense_type.dart';
import '../../../domain/enums/recurrence.dart';
import '../../providers/app_providers.dart';
import '../../providers/data_providers.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_dialogs.dart';
import '../../widgets/picker_sheets.dart';

/// Extra context passed when the form is opened from the AI flow.
class AiFormContext {
  const AiFormContext({
    required this.rawInput,
    required this.source,
    required this.parsed,
  });

  /// The raw text that was parsed.
  final String rawInput;

  /// The source label ('Text', 'Voice' or 'Receipt').
  final String source;

  /// The parsed values shown to the user for review.
  final AiParsedExpense parsed;
}

/// Arguments for opening the expense form.
class ExpenseFormArgs {
  const ExpenseFormArgs({this.initial, this.aiContext});

  /// Pre-filled expense (existing record or an AI draft).
  final Expense? initial;

  /// Present when the form is used as the AI confirmation screen.
  final AiFormContext? aiContext;
}

/// The unified add / edit / AI-confirm screen.
class ExpenseFormScreen extends ConsumerStatefulWidget {
  const ExpenseFormScreen({super.key, required this.args});

  final ExpenseFormArgs args;

  @override
  ConsumerState<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends ConsumerState<ExpenseFormScreen> {
  late final TextEditingController _amountController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _merchantController;
  late final TextEditingController _noteController;

  late ExpenseType _type;
  late String _currency;
  String? _categoryId;
  String? _accountId;
  late String _paymentMethod;
  late DateTime _dateTime;
  Recurrence _recurrence = Recurrence.none;
  bool _saving = false;

  bool get _isAiConfirm => widget.args.aiContext != null;
  bool get _isEditing => widget.args.initial != null && widget.args.initial!.id.isNotEmpty;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(settingsProvider);
    final initial = widget.args.initial;
    final ai = widget.args.aiContext?.parsed;

    _type = initial?.type ?? ExpenseType.expense;
    _currency = initial?.currency ?? settings.currency;
    _categoryId = initial?.categoryId;
    _accountId = initial?.accountId ?? settings.defaultAccountId;
    _paymentMethod = initial?.paymentMethod.isNotEmpty == true
        ? initial!.paymentMethod
        : ai?.payment ?? settings.defaultPaymentMethod;
    _dateTime = initial?.dateTime ?? DateTime.now();
    _recurrence = initial?.recurrence ?? Recurrence.none;

    _amountController = TextEditingController(
      text: initial != null && initial.amount > 0
          ? initial.amount.toStringAsFixed(2)
          : '',
    );
    _descriptionController = TextEditingController(
      text: (initial != null &&
              initial.note?.trim().isNotEmpty == true &&
              initial.merchant?.trim().isNotEmpty == true)
          ? initial.note!
          : (ai?.description ?? initial?.note ?? ''),
    );
    _merchantController = TextEditingController(text: initial?.merchant ?? '');
    _noteController = TextEditingController(
      text: _descriptionController.text.isNotEmpty &&
              initial?.merchant?.trim().isNotEmpty == true
          ? ''
          : (initial?.note ?? ''),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    _merchantController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(settingsProvider).locale;
    String t(String key) => AppStrings.t(key, locale);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing
            ? t('form.editTitle')
            : _isAiConfirm
                ? t('ai.confirmTitle')
                : t('form.addTitle')),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? '…' : t('form.save')),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            if (_isAiConfirm) _buildAiBanner(locale),
            _buildTypeSelector(t),
            const SizedBox(height: 16),
            _buildAmountCard(t),
            const SizedBox(height: 16),
            _buildDetailsCard(t),
            const SizedBox(height: 16),
            _buildClassificationCard(t, locale),
            const SizedBox(height: 16),
            _buildWhenCard(t, locale),
          ],
        ),
      ),
    );
  }

  Widget _buildAiBanner(String locale) {
    final context_ = widget.args.aiContext!;
    final missing = context_.parsed.missingFields();
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF4F6BED), Color(0xFF7C4DFF)]),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppStrings.t('ai.parsedByAi', locale),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${(context_.parsed.confidence * 100).round()}%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '“${context_.rawInput.trim()}”',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 13,
              fontStyle: FontStyle.italic,
            ),
          ),
          if (missing.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                Text(
                  AppStrings.t('ai.missingFields', locale),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                for (final field in missing)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      field,
                      style: const TextStyle(color: Colors.white, fontSize: 11),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTypeSelector(String Function(String) t) {
    return SegmentedButton<ExpenseType>(
      segments: [
        ButtonSegment(
          value: ExpenseType.expense,
          label: Text(t('form.expense')),
          icon: const Icon(Icons.remove_circle_outline),
        ),
        ButtonSegment(
          value: ExpenseType.income,
          label: Text(t('form.income')),
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
      selected: {_type},
      onSelectionChanged: (selection) =>
          setState(() => _type = selection.first),
    );
  }

  Widget _buildAmountCard(String Function(String) t) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t('form.amount'),
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                Currencies.symbolFor(_currency),
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: scheme.primary,
                    ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    filled: false,
                  ),
                ),
              ),
              _CurrencyDropdown(
                value: _currency,
                onChanged: (code) => setState(() => _currency = code),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsCard(String Function(String) t) {
    return AppCard(
      child: Column(
        children: [
          TextField(
            controller: _descriptionController,
            autofocus: !_isAiConfirm && !_isEditing,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: t('form.description'),
              prefixIcon: const Icon(Icons.label_outline),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _merchantController,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: t('form.merchant'),
              prefixIcon: const Icon(Icons.storefront_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _noteController,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: t('form.note'),
              prefixIcon: const Icon(Icons.notes_outlined),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClassificationCard(String Function(String) t, String locale) {
    final scheme = Theme.of(context).colorScheme;
    final category = ref.watch(categoryByIdProvider(_categoryId ?? ''));
    final account = ref.watch(accountByIdProvider(_accountId ?? ''));
    final categories = ref.watch(categoryListProvider).valueOrNull;
    final accounts = ref.watch(accountListProvider).valueOrNull;

    return AppCard(
      child: Column(
        children: [
          _PickerRow(
            icon: Icon(Icons.category_outlined, color: scheme.primary),
            label: t('form.category'),
            value: category?.name ?? t('common.none'),
            valueColor: category != null ? Color(category.colorValue) : null,
            onTap: categories == null
                ? null
                : () async {
                    final picked = await PickerSheets.pickCategory(
                      context,
                      categories: categories,
                      selectedId: _categoryId,
                    );
                    if (picked != null) {
                      setState(() => _categoryId = picked.id);
                    }
                  },
          ),
          const Divider(),
          _PickerRow(
            icon: Icon(Icons.credit_card_outlined, color: scheme.primary),
            label: t('form.payment'),
            value: _paymentMethod,
            onTap: () async {
              final picked = await PickerSheets.pickPaymentMethod(
                context,
                selected: _paymentMethod,
              );
              if (picked != null) {
                setState(() => _paymentMethod = picked);
              }
            },
          ),
          const Divider(),
          _PickerRow(
            icon: Icon(Icons.account_balance_wallet_outlined,
                color: scheme.primary),
            label: t('form.account'),
            value: account?.name ?? t('common.none'),
            valueColor: account != null ? Color(account.colorValue) : null,
            onTap: accounts == null || accounts.isEmpty
                ? null
                : () async {
                    final picked = await PickerSheets.pickAccount(
                      context,
                      accounts: accounts,
                      selectedId: _accountId,
                    );
                    if (picked != null) {
                      setState(() => _accountId = picked.id);
                    }
                  },
          ),
        ],
      ),
    );
  }

  Widget _buildWhenCard(String Function(String) t, String locale) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      child: Column(
        children: [
          _PickerRow(
            icon: Icon(Icons.event_outlined, color: scheme.primary),
            label: t('form.date'),
            value: DateFormatter.formatShort(_dateTime, locale: locale),
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _dateTime,
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
              );
              if (picked != null) {
                setState(() => _dateTime = DateTime(
                      picked.year,
                      picked.month,
                      picked.day,
                      _dateTime.hour,
                      _dateTime.minute,
                    ));
              }
            },
          ),
          const Divider(),
          _PickerRow(
            icon: Icon(Icons.schedule_outlined, color: scheme.primary),
            label: t('form.time'),
            value: DateFormatter.time(_dateTime, locale: locale),
            onTap: () async {
              final picked = await showTimePicker(
                context: context,
                initialTime: TimeOfDay.fromDateTime(_dateTime),
              );
              if (picked != null) {
                setState(() => _dateTime = DateTime(
                      _dateTime.year,
                      _dateTime.month,
                      _dateTime.day,
                      picked.hour,
                      picked.minute,
                    ));
              }
            },
          ),
          const Divider(),
          _PickerRow(
            icon: Icon(Icons.repeat_outlined, color: scheme.primary),
            label: t('form.recurring'),
            value: _recurrence.label,
            onTap: () async {
              final picked = await showModalBottomSheet<Recurrence>(
                context: context,
                builder: (context) => SafeArea(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final recurrence in Recurrence.values)
                        ListTile(
                          title: Text(recurrence.label),
                          trailing: recurrence == _recurrence
                              ? Icon(Icons.check, color: scheme.primary)
                              : null,
                          onTap: () => Navigator.of(context).pop(recurrence),
                        ),
                    ],
                  ),
                ),
              );
              if (picked != null) {
                setState(() => _recurrence = picked);
              }
            },
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final locale = ref.read(settingsProvider).locale;
    String t(String key) => AppStrings.t(key, locale);

    final amount = double.tryParse(_amountController.text.replaceAll(',', ''));
    if (amount == null || amount <= 0) {
      AppDialogs.snack(context, t('form.amountRequired'), error: true);
      return;
    }
    final description = _descriptionController.text.trim();
    if (description.isEmpty) {
      AppDialogs.snack(context, t('form.descriptionRequired'), error: true);
      return;
    }

    setState(() => _saving = true);
    try {
      final initial = widget.args.initial;
      final now = DateTime.now();
      final expense = Expense(
        id: initial?.id ?? '',
        amount: amount,
        currency: _currency,
        type: _type,
        categoryId: _categoryId,
        accountId: _accountId,
        paymentMethod: _paymentMethod,
        merchant: _merchantController.text.trim().isEmpty
            ? null
            : _merchantController.text.trim(),
        note: description,
        dateTime: _dateTime,
        recurrence: _recurrence,
        createdAt: initial?.createdAt ?? now,
        updatedAt: now,
      );
      await ref.read(expenseRepositoryProvider).save(expense);
      if (mounted) {
        AppDialogs.snack(
          context,
          _isEditing ? t('form.updated') : t('form.saved'),
        );
        Navigator.of(context).pop(true);
      }
    } on AppException catch (error) {
      if (mounted) {
        AppDialogs.snack(context, error.message, error: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _CurrencyDropdown extends StatelessWidget {
  const _CurrencyDropdown({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButton<String>(
      value: value,
      underline: const SizedBox.shrink(),
      borderRadius: BorderRadius.circular(12),
      items: [
        for (final currency in Currencies.all)
          DropdownMenuItem(
            value: currency.code,
            child: Text(currency.code),
          ),
      ],
      onChanged: (code) {
        if (code != null) onChanged(code);
      },
    );
  }
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
    this.onTap,
  });

  final Widget icon;
  final String label;
  final String value;
  final Color? valueColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            icon,
            const SizedBox(width: 12),
            Expanded(
              child: Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
            ),
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: valueColor ?? scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right, color: scheme.outline),
          ],
        ),
      ),
    );
  }
}
