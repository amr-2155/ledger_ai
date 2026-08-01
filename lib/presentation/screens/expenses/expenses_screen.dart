import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/expense_queries.dart';
import '../../../domain/entities/expense.dart';
import '../../providers/data_providers.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/expense_tile.dart';
import '../../widgets/money_text.dart';
import '../../widgets/skeleton_loader.dart';
import '../expense_form/expense_form_screen.dart';
import 'expense_filter_sheet.dart';

/// The expenses tab: searchable, filterable list of all transactions.
class ExpensesScreen extends ConsumerStatefulWidget {
  const ExpensesScreen({super.key});

  @override
  ConsumerState<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends ConsumerState<ExpensesScreen> {
  final TextEditingController _searchController = TextEditingController();
  ExpenseFilters _filters = const ExpenseFilters();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final locale = settings.locale;
    String t(String key) => AppStrings.t(key, locale);

    final expensesAsync = ref.watch(expenseListProvider);
    final categoriesAsync = ref.watch(categoryListProvider);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      t('expenses.title'),
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: t('expenses.filters'),
                    onPressed: () => _openFilters(context, locale, t),
                    icon: Badge(
                      isLabelVisible: _filters.isActive,
                      label: const Text('•'),
                      child: const Icon(Icons.filter_list_rounded),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: t('expenses.searchHint'),
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        ),
                ),
              ),
            ),
            if (_filters.isActive)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _filters.summary(locale),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _filters = const ExpenseFilters()),
                      child: Text(t('expenses.clearFilters')),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: expensesAsync.isLoading
                  ? const _ListSkeleton()
                  : _buildList(context, ref, expensesAsync.valueOrNull ?? const [],
                      categoriesAsync.valueOrNull ?? const [], settings.currency, locale, t),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(
    BuildContext context,
    WidgetRef ref,
    List<Expense> expenses,
    List categories,
    String currency,
    String locale,
    String Function(String) t,
  ) {
    final categoriesById = {for (final c in categories) c.id: c};
    final query = _searchController.text.trim();

    final filtered = expenses.where((expense) {
      final searchMatch = ExpenseQueries.matchesSearch(expense, query);
      return searchMatch && _filters.apply(expense);
    }).toList();

    final total = ExpenseQueries.sum(filtered);

    if (filtered.isEmpty) {
      return EmptyState(
        icon: Icons.receipt_long_outlined,
        title: t('expenses.empty'),
        subtitle: t('expenses.emptyHint'),
      );
    }

    // Group by calendar day.
    final groups = <DateTime, List<Expense>>{};
    for (final expense in filtered) {
      final day = DateTime(expense.dateTime.year, expense.dateTime.month, expense.dateTime.day);
      groups.putIfAbsent(day, () => []).add(expense);
    }
    final days = groups.keys.toList()..sort((a, b) => b.compareTo(a));

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
      itemCount: days.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Text(
                  '${t('expenses.total')}: ',
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
                MoneyText(
                  amount: total,
                  currencyCode: currency,
                  locale: locale,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ],
            ),
          );
        }
        final day = days[index - 1];
        final dayExpenses = groups[day]!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 6),
              child: Text(
                DateFormatter.dayGroupLabel(day, locale: locale),
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  for (var i = 0; i < dayExpenses.length; i++) ...[
                    if (i > 0) const Divider(indent: 56, endIndent: 12),
                    ExpenseTile(
                      expense: dayExpenses[i],
                      category: categoriesById[dayExpenses[i].categoryId],
                      locale: locale,
                      onTap: () async {
                        final saved = await context.push<bool>(
                          '/expense/form',
                          extra: ExpenseFormArgs(initial: dayExpenses[i]),
                        );
                        if (saved == true && mounted) {
                          setState(() {});
                        }
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _openFilters(
    BuildContext context,
    String locale,
    String Function(String) t,
  ) async {
    final categories = ref.read(categoriesNowProvider);
    final result = await showModalBottomSheet<ExpenseFilters>(
      context: context,
      isScrollControlled: true,
      builder: (context) => ExpenseFilterSheet(
        categories: categories,
        current: _filters,
        locale: locale,
      ),
    );
    if (result != null) {
      setState(() => _filters = result);
    }
  }
}

class _ListSkeleton extends StatelessWidget {
  const _ListSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: 6,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Row(
          children: [
            SkeletonLoader(width: 44, height: 44, radius: 14),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonLoader(width: 120, height: 14),
                  SizedBox(height: 8),
                  SkeletonLoader(width: 80, height: 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
