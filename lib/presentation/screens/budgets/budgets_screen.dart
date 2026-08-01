import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/utils/expense_queries.dart';
import '../../../core/utils/money_formatter.dart';
import '../../../domain/entities/budget.dart';
import '../../../domain/entities/category.dart';
import '../../../domain/entities/expense.dart';
import '../../providers/app_providers.dart';
import '../../providers/data_providers.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/category_avatar.dart';

/// CRUD screen for monthly budgets.
class BudgetsScreen extends ConsumerWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final locale = settings.locale;
    String t(String key) => AppStrings.t(key, locale);
    final budgetsAsync = ref.watch(budgetListProvider);
    final expensesAsync = ref.watch(expenseListProvider);
    final categoriesAsync = ref.watch(categoryListProvider);

    return Scaffold(
      appBar: AppBar(title: Text(t('budgets.title'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(
          context,
          ref,
          locale,
          categoriesAsync.valueOrNull ?? const [],
        ),
        icon: const Icon(Icons.add),
        label: Text(t('budgets.add')),
      ),
      body: budgetsAsync.isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildList(
              context,
              ref,
              budgetsAsync.valueOrNull ?? const [],
              expensesAsync.valueOrNull ?? const [],
              categoriesAsync.valueOrNull ?? const [],
              settings.currency,
              locale,
              t,
            ),
    );
  }

  Widget _buildList(
    BuildContext context,
    WidgetRef ref,
    List<Budget> budgets,
    List<Expense> expenses,
    List<Category> categories,
    String currency,
    String locale,
    String Function(String) t,
  ) {
    if (budgets.isEmpty) {
      return EmptyState(
        icon: Icons.savings_outlined,
        title: t('budgets.empty'),
        subtitle: t('budgets.emptyHint'),
        action: FilledButton.icon(
          onPressed: () => _openEditor(context, ref, locale, categories),
          icon: const Icon(Icons.add),
          label: Text(t('budgets.add')),
        ),
      );
    }

    final categoriesById = {for (final c in categories) c.id: c};
    final now = DateTime.now();
    final monthExpenses = ExpenseQueries.inMonth(expenses, now);

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      itemCount: budgets.length,
      itemBuilder: (context, index) {
        final budget = budgets[index];
        final category = budget.categoryId == null
            ? null
            : categoriesById[budget.categoryId];

        final spent = budget.categoryId == null
            ? ExpenseQueries.sum(monthExpenses)
            : monthExpenses
                .where((expense) => expense.categoryId == budget.categoryId)
                .fold<double>(0, (sum, expense) => sum + expense.amount);

        final ratio = (spent / budget.amount).clamp(0.0, 1.0);
        final over = spent > budget.amount;
        final scheme = Theme.of(context).colorScheme;

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: AppCard(
            onTap: () => _openEditor(context, ref, locale, categories, budget: budget),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (category != null) ...[
                      CategoryAvatar(
                        iconKey: category.iconKey,
                        colorValue: category.colorValue,
                        size: 38,
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: Text(
                        category?.name ?? t('budgets.overall'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Text(
                      MoneyFormatter.format(
                        budget.amount,
                        currencyCode: currency,
                        locale: locale,
                      ),
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 8,
                    backgroundColor: scheme.surfaceContainerHighest,
                    color: over ? scheme.error : scheme.primary,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      '${t('budgets.spent')}: ${MoneyFormatter.format(spent, currencyCode: currency, locale: locale)}',
                      style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                    ),
                    const Spacer(),
                    Text(
                      over
                          ? '${t('budgets.over')} ${MoneyFormatter.format(spent - budget.amount, currencyCode: currency, locale: locale)}'
                          : '${t('budgets.left')}: ${MoneyFormatter.format(budget.amount - spent, currencyCode: currency, locale: locale)}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: over ? scheme.error : scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openEditor(
    BuildContext context,
    WidgetRef ref,
    String locale,
    List<Category> categories, {
    Budget? budget,
  }) async {
    final result = await showModalBottomSheet<BudgetEditorResult>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _BudgetEditorSheet(
        budget: budget,
        categories: categories,
        locale: locale,
      ),
    );
    if (result == null) return;

    final repository = ref.read(budgetRepositoryProvider);
    if (result.delete) {
      if (result.budget != null) await repository.delete(result.budget!.id);
      return;
    }
    if (result.budget != null) {
      await repository.save(result.budget!);
    }
  }
}

/// The result of closing the budget editor.
class BudgetEditorResult {
  const BudgetEditorResult.save(Budget this.budget) : delete = false;

  const BudgetEditorResult.delete(Budget this.budget) : delete = true;

  final Budget? budget;
  final bool delete;
}

class _BudgetEditorSheet extends StatefulWidget {
  const _BudgetEditorSheet({
    required this.budget,
    required this.categories,
    required this.locale,
  });

  final Budget? budget;
  final List<Category> categories;
  final String locale;

  @override
  State<_BudgetEditorSheet> createState() => _BudgetEditorSheetState();
}

class _BudgetEditorSheetState extends State<_BudgetEditorSheet> {
  late final TextEditingController _amountController;
  String? _categoryId;
  late final Budget _draft;

  @override
  void initState() {
    super.initState();
    _draft = widget.budget ??
        Budget(id: '', amount: 0, createdAt: DateTime.now());
    _amountController = TextEditingController(
      text: _draft.amount == 0 ? '' : _draft.amount.toStringAsFixed(2),
    );
    _categoryId = _draft.categoryId;
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String t(String key) => AppStrings.t(key, widget.locale);
    final scheme = Theme.of(context).colorScheme;
    final isEdit = widget.budget != null;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isEdit ? t('budgets.edit') : t('budgets.add'),
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            autofocus: !isEdit,
            decoration: InputDecoration(
              labelText: t('budgets.amount'),
              prefixIcon: const Icon(Icons.payments_outlined, size: 20),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            t('budgets.category'),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: Text(t('budgets.allCategories')),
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
          const SizedBox(height: 24),
          Row(
            children: [
              if (isEdit)
                TextButton.icon(
                  onPressed: () => _delete(context),
                  icon: const Icon(Icons.delete_outline),
                  label: Text(t('common.delete')),
                  style: TextButton.styleFrom(foregroundColor: scheme.error),
                ),
              const Spacer(),
              FilledButton(
                onPressed: _save,
                child: Text(t('common.save')),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  void _save() {
    final amount = double.tryParse(_amountController.text);
    if (amount == null || amount <= 0) return;
    Navigator.of(context).pop(
      BudgetEditorResult.save(
        _draft.copyWith(
          amount: amount,
          categoryId: _categoryId,
          clearCategoryId: _categoryId == null,
        ),
      ),
    );
  }

  Future<void> _delete(BuildContext context) async {
    String t(String key) => AppStrings.t(key, widget.locale);
    final confirmed = await AppDialogs.confirm(
      context,
      title: t('budgets.deleteTitle'),
      message: t('budgets.deleteMessage'),
      confirmLabel: t('common.delete'),
      destructive: true,
    );
    if (confirmed) {
      if (!context.mounted) return;
      Navigator.of(context).pop(BudgetEditorResult.delete(_draft));
    }
  }
}
