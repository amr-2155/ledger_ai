import 'package:flutter/material.dart';

import '../../core/constants/icon_registry.dart';
import '../../domain/entities/account.dart';
import '../../domain/entities/category.dart';
import '../../domain/enums/payment_method.dart';
import 'category_avatar.dart';

/// Bottom sheet pickers shared by the expense form and the filters.
class PickerSheets {
  PickerSheets._();

  /// Lets the user pick a category from [categories].
  static Future<Category?> pickCategory(
    BuildContext context, {
    required List<Category> categories,
    String? selectedId,
  }) async {
    return showModalBottomSheet<Category>(
      context: context,
      builder: (context) => _CategorySheet(
        categories: categories,
        selectedId: selectedId,
      ),
    );
  }

  /// Lets the user pick an account from [accounts].
  static Future<Account?> pickAccount(
    BuildContext context, {
    required List<Account> accounts,
    String? selectedId,
  }) async {
    return showModalBottomSheet<Account>(
      context: context,
      builder: (context) => _AccountSheet(
        accounts: accounts,
        selectedId: selectedId,
      ),
    );
  }

  /// Lets the user pick a payment method label.
  static Future<String?> pickPaymentMethod(
    BuildContext context, {
    String? selected,
    List<String> customMethods = const [],
  }) async {
    return showModalBottomSheet<String>(
      context: context,
      builder: (context) => _PaymentMethodSheet(
        selected: selected,
        customMethods: customMethods,
      ),
    );
  }
}

class _SheetScaffold extends StatelessWidget {
  const _SheetScaffold({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                title,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 12),
            Flexible(child: child),
          ],
        ),
      ),
    );
  }
}

class _CategorySheet extends StatelessWidget {
  const _CategorySheet({required this.categories, this.selectedId});

  final List<Category> categories;
  final String? selectedId;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ordered = [...categories]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return _SheetScaffold(
      title: 'Select category',
      child: GridView.builder(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.05,
        ),
        itemCount: ordered.length,
        itemBuilder: (context, index) {
          final category = ordered[index];
          final selected = category.id == selectedId;
          final color = Color(category.colorValue);
          return Material(
            color: selected
                ? color.withValues(alpha: 0.18)
                : scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              onTap: () => Navigator.of(context).pop(category),
              borderRadius: BorderRadius.circular(16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    IconRegistry.resolve(category.iconKey),
                    color: selected ? color : scheme.onSurfaceVariant,
                    size: 26,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    category.name,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected ? color : null,
                        ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AccountSheet extends StatelessWidget {
  const _AccountSheet({required this.accounts, this.selectedId});

  final List<Account> accounts;
  final String? selectedId;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return _SheetScaffold(
      title: 'Select account',
      child: ListView.builder(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: accounts.length,
        itemBuilder: (context, index) {
          final account = accounts[index];
          final selected = account.id == selectedId;
          final color = Color(account.colorValue);
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: selected
                  ? color.withValues(alpha: 0.14)
                  : scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(14),
              child: ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: selected ? color : Colors.transparent,
                    width: 1.4,
                  ),
                ),
                leading: CategoryAvatar(
                  iconKey: account.iconKey,
                  colorValue: account.colorValue,
                  size: 38,
                ),
                title: Text(
                  account.name,
                  style: TextStyle(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                trailing: selected
                    ? Icon(Icons.check_circle, color: color)
                    : null,
                onTap: () => Navigator.of(context).pop(account),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PaymentMethodSheet extends StatelessWidget {
  const _PaymentMethodSheet({this.selected, this.customMethods = const []});

  final String? selected;
  final List<String> customMethods;

  @override
  Widget build(BuildContext context) {
    final options = <String>[
      ...PaymentMethod.labels,
      ...customMethods.where((m) => PaymentMethod.fromLabel(m) == null),
    ];
    return _SheetScaffold(
      title: 'Payment method',
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final label in options)
            ChoiceChip(
              label: Text(label),
              selected: label == selected,
              showCheckmark: false,
              onSelected: (_) => Navigator.of(context).pop(label),
            ),
        ],
      ),
    );
  }
}
