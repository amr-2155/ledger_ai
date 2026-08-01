import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/expense_queries.dart';
import '../../../core/utils/money_formatter.dart';
import '../../../domain/entities/app_settings.dart';
import '../../../domain/entities/budget.dart';
import '../../../domain/entities/category.dart';
import '../../../domain/entities/expense.dart';
import '../../../domain/enums/expense_type.dart';
import '../../providers/data_providers.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/expense_tile.dart';
import '../../widgets/money_text.dart';
import '../../widgets/section_header.dart';
import '../../widgets/skeleton_loader.dart';
import '../expense_form/expense_form_screen.dart';
import 'dashboard_charts.dart';

/// The home dashboard.
///
/// Surfaces the day's spending, monthly totals, budget progress, recent
/// expenses and chart-based insights in a single scrollable view.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final locale = settings.locale;
    String t(String key) => AppStrings.t(key, locale);

    final expensesAsync = ref.watch(expenseListProvider);
    final categoriesAsync = ref.watch(categoryListProvider);
    final budgetsAsync = ref.watch(budgetListProvider);

    return RefreshIndicator(
      onRefresh: () async => ref.refresh(expenseListProvider.future),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: _Header(locale: locale, tagline: t('app.tagline'))),
          if (expensesAsync.isLoading || categoriesAsync.isLoading)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  children: [
                    SkeletonCard(height: 140),
                    SizedBox(height: 14),
                    SkeletonCard(height: 110),
                    SizedBox(height: 14),
                    SkeletonCard(height: 240),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
              sliver: SliverList.list(
                children: [
                  if (expensesAsync.hasError)
                    SizedBox(
                      height: 260,
                      child: EmptyState(
                        icon: Icons.cloud_off_outlined,
                        title: t('common.error'),
                        action: OutlinedButton.icon(
                          onPressed: () => ref.refresh(expenseListProvider.future),
                          icon: const Icon(Icons.refresh),
                          label: Text(t('common.retry')),
                        ),
                      ),
                    )
                  else
                    _DashboardContent(
                      expenses: expensesAsync.valueOrNull ?? const [],
                      categories: categoriesAsync.valueOrNull ?? const [],
                      budgets: budgetsAsync.valueOrNull ?? const [],
                      settings: settings,
                      t: t,
                      locale: locale,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({
    required this.expenses,
    required this.categories,
    required this.budgets,
    required this.settings,
    required this.t,
    required this.locale,
  });

  final List<Expense> expenses;
  final List<Category> categories;
  final List<Budget> budgets;
  final AppSettings settings;
  final String Function(String) t;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final monthExpenses = ExpenseQueries.inMonth(expenses, now);
    final todayExpenses = ExpenseQueries.onDay(expenses, now);
    final monthIncome = ExpenseQueries.sum(monthExpenses, type: ExpenseType.income);
    final monthSpent = ExpenseQueries.sum(monthExpenses) - monthIncome;

    final categoriesById = {for (final c in categories) c.id: c};
    final recent = expenses.take(AppConstants.dashboardRecentLimit).toList();
    final pieData = ExpenseQueries.byCategory(monthExpenses);
    final series = ExpenseQueries.monthlySeries(expenses, now: now, months: 6);
    final merchants = ExpenseQueries.byMerchant(
      monthExpenses,
      limit: AppConstants.dashboardTopMerchantsLimit,
    );
    final currency = settings.currency;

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

    String fmt(double amount) =>
        MoneyFormatter.format(amount, currencyCode: currency, locale: locale);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _SummaryCard(
                label: t('dashboard.todaySpending'),
                amount: ExpenseQueries.sum(todayExpenses),
                currency: currency,
                locale: locale,
                icon: Icons.today_outlined,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SummaryCard(
                label: t('dashboard.thisMonth'),
                amount: monthSpent,
                currency: currency,
                locale: locale,
                icon: Icons.calendar_month_outlined,
              ),
            ),
          ],
        ),
        if (budgets.isNotEmpty) ...[
          const SizedBox(height: 16),
          _BudgetProgressCard(
            monthExpenses: monthExpenses,
            budgets: budgets,
            currency: currency,
            locale: locale,
            t: t,
          ),
        ],
        const SizedBox(height: 24),
        if (recent.isEmpty)
          SizedBox(
            height: 260,
            child: EmptyState(
              icon: Icons.savings_outlined,
              title: t('dashboard.noExpensesYet'),
              subtitle: t('dashboard.noExpensesHint'),
            ),
          )
        else ...[
          SectionHeader(
            title: t('dashboard.recentExpenses'),
            actionLabel: t('dashboard.viewAll'),
            onAction: () => context.go('/expenses'),
          ),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                for (var i = 0; i < recent.length; i++) ...[
                  if (i > 0) const Divider(indent: 56, endIndent: 12),
                  ExpenseTile(
                    expense: recent[i],
                    category: categoriesById[recent[i].categoryId],
                    locale: locale,
                    onTap: () => context.push(
                      '/expense/form',
                      extra: ExpenseFormArgs(initial: recent[i]),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
        if (pieData.isNotEmpty) ...[
          const SizedBox(height: 24),
          SectionHeader(title: t('dashboard.spendingByCategory')),
          AppCard(
            child: Column(
              children: [
                CategoryPieChart(
                  data: pieData,
                  categoryColor: categoryColor,
                  emptyLabel: t('stats.noData'),
                ),
                const SizedBox(height: 8),
                for (final entry in _topSlices(pieData, 4))
                  PieLegendRow(
                    label: categoryName(entry.key),
                    value: fmt(entry.value),
                    color: categoryColor(entry.key),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 24),
        SectionHeader(title: t('dashboard.monthlySpending')),
        AppCard(child: MonthlyBarChart(series: series, formatAmount: fmt)),
        if (merchants.isNotEmpty) ...[
          const SizedBox(height: 24),
          SectionHeader(title: t('dashboard.topMerchants')),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                for (var i = 0; i < merchants.length; i++)
                  _TopMerchantTile(
                    rank: i + 1,
                    name: merchants[i].key,
                    amount: merchants[i].value,
                    currency: currency,
                    locale: locale,
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.locale, required this.tagline});

  final String locale;
  final String tagline;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF4F6BED), Color(0xFF7C4DFF)],
              ),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(Icons.auto_awesome, color: Colors.white),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFormatter.formatMedium(DateTime.now(), locale: locale),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                Text(
                  tagline,
                  style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.amount,
    required this.currency,
    required this.locale,
    required this.icon,
  });

  final String label;
  final double amount;
  final String currency;
  final String locale;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: scheme.primary, size: 22),
          const SizedBox(height: 12),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          MoneyText(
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

class _BudgetProgressCard extends StatelessWidget {
  const _BudgetProgressCard({
    required this.monthExpenses,
    required this.budgets,
    required this.currency,
    required this.locale,
    required this.t,
  });

  final List<Expense> monthExpenses;
  final List<Budget> budgets;
  final String currency;
  final String locale;
  final String Function(String) t;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final monthly = budgets.where((budget) => budget.resetMonthly).toList();
    if (monthly.isEmpty) return const SizedBox.shrink();

    final overallBudget = monthly
        .where((budget) => budget.categoryId == null)
        .fold<double>(0, (sum, budget) => sum + budget.amount);
    final effectiveBudget = overallBudget > 0
        ? overallBudget
        : monthly.fold<double>(0, (sum, budget) => sum + budget.amount);
    if (effectiveBudget <= 0) return const SizedBox.shrink();

    final spent = ExpenseQueries.sum(monthExpenses);
    final ratio = (spent / effectiveBudget).clamp(0.0, 1.0);
    final over = spent > effectiveBudget;
    final remaining = effectiveBudget - spent;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(t('dashboard.budget'), style: const TextStyle(fontWeight: FontWeight.w700)),
              const Spacer(),
              Text(
                over
                    ? '${t('budgets.over')} ${MoneyFormatter.format(remaining.abs(), currencyCode: currency, locale: locale)}'
                    : '${MoneyFormatter.format(remaining, currencyCode: currency, locale: locale)} ${t('dashboard.budgetLeft')}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: over ? scheme.error : scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 10,
              backgroundColor: scheme.surfaceContainerHighest,
              color: over ? scheme.error : scheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${MoneyFormatter.format(spent, currencyCode: currency, locale: locale)} / ${MoneyFormatter.format(effectiveBudget, currencyCode: currency, locale: locale)}',
            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _TopMerchantTile extends StatelessWidget {
  const _TopMerchantTile({
    required this.rank,
    required this.name,
    required this.amount,
    required this.currency,
    required this.locale,
  });

  final int rank;
  final String name;
  final double amount;
  final String currency;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = [scheme.primary, scheme.secondary, scheme.tertiary][rank - 1];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Text(
              '$rank',
              style: TextStyle(fontWeight: FontWeight.w800, color: color, fontSize: 13),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          MoneyText(
            amount: amount,
            currencyCode: currency,
            locale: locale,
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ],
      ),
    );
  }
}

List<MapEntry<String, double>> _topSlices(Map<String, double> data, int limit) {
  final entries = data.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  return entries.take(limit).toList();
}
