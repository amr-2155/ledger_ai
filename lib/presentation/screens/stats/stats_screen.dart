import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/utils/expense_queries.dart';
import '../../../core/utils/money_formatter.dart';
import '../../../domain/entities/category.dart';
import '../../../domain/entities/expense.dart';
import '../../../domain/enums/expense_type.dart';
import '../../providers/data_providers.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/money_text.dart';
import '../../widgets/section_header.dart';
import '../dashboard/dashboard_charts.dart';

/// A period selector for the statistics screen.
enum StatsPeriod {
  thisMonth('filter.period.thisMonth'),
  last3Months('filter.period.last3Months'),
  thisYear('filter.period.thisYear'),
  allTime('filter.period.all');

  const StatsPeriod(this.key);

  final String key;
}

/// Charts and aggregated numbers for the selected period.
class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  StatsPeriod _period = StatsPeriod.thisMonth;

  (DateTime?, DateTime?) _window(DateTime now) {
    switch (_period) {
      case StatsPeriod.thisMonth:
        return (DateTime(now.year, now.month, 1), DateTime(now.year, now.month + 1, 1));
      case StatsPeriod.last3Months:
        return (
          DateTime(now.year, now.month - 2, 1),
          DateTime(now.year, now.month + 1, 1),
        );
      case StatsPeriod.thisYear:
        return (DateTime(now.year, 1, 1), DateTime(now.year + 1, 1, 1));
      case StatsPeriod.allTime:
        return (null, null);
    }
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
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      t('stats.title'),
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                children: [
                  for (final period in StatsPeriod.values)
                    ChoiceChip(
                      label: Text(t(period.key)),
                      selected: _period == period,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _period = period),
                    ),
                ],
              ),
            ),
            Expanded(
              child: expensesAsync.isLoading || categoriesAsync.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _buildContent(
                      context,
                      t,
                      locale,
                      expensesAsync.valueOrNull ?? const [],
                      categoriesAsync.valueOrNull ?? const [],
                      settings.currency,
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    String Function(String) t,
    String locale,
    List<Expense> expenses,
    List<Category> categories,
    String currency,
  ) {
    final now = DateTime.now();
    final (start, end) = _window(now);
    final windowExpenses = start == null
        ? expenses
        : ExpenseQueries.between(
            expenses,
            start: start,
            end: end!,
          );

    if (windowExpenses.isEmpty) {
      return EmptyState(
        icon: Icons.insights_outlined,
        title: t('stats.noData'),
      );
    }

    final categoriesById = {for (final c in categories) c.id: c};
    final spent = ExpenseQueries.sum(windowExpenses, type: ExpenseType.expense);
    final income = ExpenseQueries.sum(windowExpenses, type: ExpenseType.income);
    final pieData = ExpenseQueries.byCategory(windowExpenses);
    final series = ExpenseQueries.monthlySeries(
      expenses,
      now: now,
      months: 6,
    );
    final merchants = ExpenseQueries.byMerchant(windowExpenses, limit: 5);

    String fmt(double amount) =>
        MoneyFormatter.format(amount, currencyCode: currency, locale: locale);

    Color categoryColor(String id) {
      final category = categoriesById[id];
      return category == null
          ? Theme.of(context).colorScheme.outlineVariant
          : Color(category.colorValue);
    }

    String categoryName(String id) {
      final category = categoriesById[id];
      return category == null ? t('common.other') : category.name;
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      children: [
        Row(
          children: [
            Expanded(
              child: _StatTile(
                label: t('stats.totalSpent'),
                amount: spent,
                currency: currency,
                locale: locale,
                color: Theme.of(context).colorScheme.error,
                icon: Icons.arrow_downward_rounded,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatTile(
                label: t('stats.totalIncome'),
                amount: income,
                currency: currency,
                locale: locale,
                color: Theme.of(context).colorScheme.tertiary,
                icon: Icons.arrow_upward_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatTile(
                label: t('stats.net'),
                amount: income - spent,
                currency: currency,
                locale: locale,
                color: Theme.of(context).colorScheme.primary,
                icon: Icons.compare_arrows_rounded,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatTile(
                label: t('stats.transactions'),
                amount: windowExpenses.length.toDouble(),
                currency: currency,
                locale: locale,
                color: Theme.of(context).colorScheme.secondary,
                icon: Icons.receipt_long_rounded,
                isCount: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        SectionHeader(title: t('stats.byCategory')),
        AppCard(
          child: Column(
            children: [
              CategoryPieChart(
                data: pieData,
                categoryColor: categoryColor,
                emptyLabel: t('stats.noData'),
              ),
              const SizedBox(height: 8),
              for (final entry in _sorted(pieData))
                PieLegendRow(
                  label: categoryName(entry.key),
                  value: fmt(entry.value),
                  color: categoryColor(entry.key),
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        SectionHeader(title: t('stats.monthlyTrend')),
        AppCard(child: MonthlyBarChart(series: series, formatAmount: fmt)),
        if (merchants.isNotEmpty) ...[
          const SizedBox(height: 24),
          SectionHeader(title: t('stats.topMerchants')),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                for (final entry in merchants)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                    leading: CircleAvatar(
                      backgroundColor: Theme.of(context)
                          .colorScheme
                          .primaryContainer
                          .withValues(alpha: 0.6),
                      child: Icon(
                        Icons.storefront_outlined,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                    ),
                    title: Text(
                      entry.key,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    trailing: MoneyText(
                      amount: entry.value,
                      currencyCode: currency,
                      locale: locale,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }

  List<MapEntry<String, double>> _sorted(Map<String, double> data) {
    final entries = data.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return entries;
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.amount,
    required this.currency,
    required this.locale,
    required this.color,
    required this.icon,
    this.isCount = false,
  });

  final String label;
  final double amount;
  final String currency;
  final String locale;
  final Color color;
  final IconData icon;
  final bool isCount;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          isCount
              ? Text(
                  '${amount.toInt()}',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                )
              : MoneyText(
                  amount: amount,
                  currencyCode: currency,
                  locale: locale,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
        ],
      ),
    );
  }
}
