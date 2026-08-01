import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/constants/currencies.dart';
import '../../../core/constants/icon_registry.dart';
import '../../../core/utils/expense_queries.dart';
import '../../../core/utils/money_formatter.dart';
import '../../../domain/entities/account.dart';
import '../../../domain/entities/expense.dart';
import '../../../domain/enums/expense_type.dart';
import '../../providers/app_providers.dart';
import '../../providers/data_providers.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_dialogs.dart';
import '../../widgets/category_avatar.dart';
import '../../widgets/empty_state.dart';

/// CRUD screen for accounts / wallets.
class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  static const List<Color> palette = [
    Color(0xFF66BB6A),
    Color(0xFF42A5F5),
    Color(0xFF26A69A),
    Color(0xFFFFCA28),
    Color(0xFFAB47BC),
    Color(0xFF7E57C2),
    Color(0xFFEF5350),
    Color(0xFFFF7043),
    Color(0xFF90A4AE),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final locale = settings.locale;
    String t(String key) => AppStrings.t(key, locale);
    final accountsAsync = ref.watch(accountListProvider);
    final expensesAsync = ref.watch(expenseListProvider);

    return Scaffold(
      appBar: AppBar(title: Text(t('accounts.title'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context, ref, locale),
        icon: const Icon(Icons.add),
        label: Text(t('accounts.add')),
      ),
      body: accountsAsync.isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildList(
              context,
              ref,
              accountsAsync.valueOrNull ?? const [],
              expensesAsync.valueOrNull ?? const [],
              settings.currency,
              locale,
              t,
            ),
    );
  }

  Widget _buildList(
    BuildContext context,
    WidgetRef ref,
    List<Account> accounts,
    List<Expense> expenses,
    String defaultCurrency,
    String locale,
    String Function(String) t,
  ) {
    if (accounts.isEmpty) {
      return EmptyState(
        icon: Icons.account_balance_wallet_outlined,
        title: t('accounts.empty'),
        action: FilledButton.icon(
          onPressed: () => _openEditor(context, ref, locale),
          icon: const Icon(Icons.add),
          label: Text(t('accounts.add')),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      itemCount: accounts.length,
      itemBuilder: (context, index) {
        final account = accounts[index];
        final linkedExpenses = expenses
            .where((expense) => expense.accountId == account.id)
            .toList();
        final balance = account.startingBalance +
            ExpenseQueries.sum(linkedExpenses, type: ExpenseType.income) -
            ExpenseQueries.sum(linkedExpenses, type: ExpenseType.expense);
        final currency = account.currency ?? defaultCurrency;

        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            onTap: () => _openEditor(context, ref, locale, account: account),
            child: Row(
              children: [
                CategoryAvatar(
                  iconKey: account.iconKey,
                  colorValue: account.colorValue,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        account.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      if (account.isArchived)
                        Text(
                          'Archived',
                          style: TextStyle(
                            fontSize: 11,
                            color: Theme.of(context).colorScheme.outline,
                          ),
                        ),
                    ],
                  ),
                ),
                Text(
                  MoneyFormatter.format(
                    balance,
                    currencyCode: currency,
                    locale: locale,
                  ),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                Icon(
                  Icons.chevron_right,
                  color: Theme.of(context).colorScheme.outline,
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
    String locale, {
    Account? account,
  }) async {
    final result = await showModalBottomSheet<AccountEditorResult>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _AccountEditorSheet(
        account: account,
        palette: palette,
        locale: locale,
      ),
    );
    if (result == null) return;

    final repository = ref.read(accountRepositoryProvider);
    if (result.delete) {
      if (result.account != null) await repository.delete(result.account!.id);
      return;
    }
    if (result.account != null) {
      await repository.save(result.account!);
    }
  }
}

/// The result of closing the account editor.
class AccountEditorResult {
  const AccountEditorResult.save(Account this.account) : delete = false;

  const AccountEditorResult.delete(Account this.account) : delete = true;

  final Account? account;
  final bool delete;
}

class _AccountEditorSheet extends StatefulWidget {
  const _AccountEditorSheet({
    required this.account,
    required this.palette,
    required this.locale,
  });

  final Account? account;
  final List<Color> palette;
  final String locale;

  @override
  State<_AccountEditorSheet> createState() => _AccountEditorSheetState();
}

class _AccountEditorSheetState extends State<_AccountEditorSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _balanceController;
  late String _iconKey;
  late int _colorValue;
  late String? _currency;
  late final Account _draft;

  static const List<String> _iconKeys = [
    'cash', 'wallet', 'bank', 'credit_card', 'savings', 'phone_pay',
    'investment', 'chart', 'work', 'gift', 'home', 'car',
  ];

  @override
  void initState() {
    super.initState();
    _draft = widget.account ??
        Account(id: '', name: '', startingBalance: 0, createdAt: DateTime.now());
    _nameController = TextEditingController(text: _draft.name);
    _balanceController = TextEditingController(
      text: _draft.startingBalance == 0
          ? ''
          : _draft.startingBalance.toStringAsFixed(2),
    );
    _iconKey = _draft.iconKey;
    _colorValue = _draft.colorValue;
    _currency = _draft.currency;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String t(String key) => AppStrings.t(key, widget.locale);
    final scheme = Theme.of(context).colorScheme;
    final isEdit = widget.account != null;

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
              isEdit ? t('accounts.edit') : t('accounts.add'),
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              autofocus: !isEdit,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: t('accounts.name')),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _balanceController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: t('accounts.startingBalance'),
                      prefixIcon: const Icon(Icons.payments_outlined, size: 20),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _currency ?? '',
                    decoration: InputDecoration(labelText: t('accounts.currency')),
                    items: [
                      const DropdownMenuItem<String>(
                        value: '',
                        child: Text('Default'),
                      ),
                      for (final currency in Currencies.all)
                        DropdownMenuItem(
                          value: currency.code,
                          child: Text(currency.code),
                        ),
                    ],
                    onChanged: (code) => setState(() => _currency = code),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              t('categories.icon'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final key in _iconKeys)
                  InkWell(
                    onTap: () => setState(() => _iconKey = key),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: key == _iconKey
                            ? scheme.primaryContainer
                            : scheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        IconRegistry.resolve(key),
                        size: 20,
                        color: key == _iconKey
                            ? scheme.onPrimaryContainer
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              t('categories.color'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final color in widget.palette)
                  InkWell(
                    onTap: () => setState(() => _colorValue = color.toARGB32()),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: _colorValue == color.toARGB32()
                            ? Border.all(color: scheme.onSurface, width: 2.5)
                            : null,
                      ),
                      child: _colorValue == color.toARGB32()
                          ? Icon(Icons.check, color: Colors.white, size: 18)
                          : null,
                    ),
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
          ],
        ),
      ),
    );
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    final balance = double.tryParse(_balanceController.text) ?? 0;
    Navigator.of(context).pop(
      AccountEditorResult.save(
        _draft.copyWith(
          name: name,
          iconKey: _iconKey,
          colorValue: _colorValue,
          startingBalance: balance,
          currency: _currency == null || _currency!.isEmpty ? null : _currency,
        ),
      ),
    );
  }

  Future<void> _delete(BuildContext context) async {
    String t(String key) => AppStrings.t(key, widget.locale);
    final confirmed = await AppDialogs.confirm(
      context,
      title: t('accounts.deleteTitle'),
      message: t('accounts.deleteMessage'),
      confirmLabel: t('common.delete'),
      destructive: true,
    );
    if (confirmed) {
      if (!context.mounted) return;
      Navigator.of(context).pop(AccountEditorResult.delete(_draft));
    }
  }
}
