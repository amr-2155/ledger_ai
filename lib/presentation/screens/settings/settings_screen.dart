import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/currencies.dart';
import '../../../core/constants/languages.dart';
import '../../../core/errors/app_exceptions.dart';
import '../../../data/services/export/export_service.dart';
import '../../../domain/entities/expense.dart';
import '../../../domain/enums/theme_mode_preference.dart';
import '../../providers/app_providers.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_dialogs.dart';

/// The settings tab.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final locale = settings.locale;
    String t(String key) => AppStrings.t(key, locale);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
          children: [
            Text(
              t('settings.title'),
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            _SectionLabel(t('settings.currency')),
            AppCard(
              child: RadioGroup<String>(
                groupValue: settings.currency,
                onChanged: (code) {
                  if (code != null) {
                    ref.read(settingsProvider.notifier).setCurrency(code);
                  }
                },
                child: Column(
                  children: [
                    for (final currency in Currencies.all.take(8))
                      RadioListTile<String>(
                        value: currency.code,
                        title: Text('${currency.code} — ${currency.name}'),
                        dense: true,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            _SectionLabel(t('settings.language')),
            AppCard(
              child: RadioGroup<String>(
                groupValue: settings.locale,
                onChanged: (code) {
                  if (code != null) {
                    ref.read(settingsProvider.notifier).setLocale(code);
                  }
                },
                child: Column(
                  children: [
                    for (final language in Languages.all)
                      RadioListTile<String>(
                        value: language.code,
                        title: Text('${language.nativeName} (${language.name})'),
                        dense: true,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            _SectionLabel(t('settings.theme')),
            AppCard(
              child: Column(
                children: [
                  RadioGroup<ThemeModePreference>(
                    groupValue: settings.themeMode,
                    onChanged: (mode) {
                      if (mode != null) {
                        ref.read(settingsProvider.notifier).setThemeMode(mode);
                      }
                    },
                    child: Column(
                      children: [
                        for (final mode in ThemeModePreference.values)
                          RadioListTile<ThemeModePreference>(
                            value: mode,
                            title: Text(t('settings.theme.${mode.name}')),
                            dense: true,
                          ),
                      ],
                    ),
                  ),
                  SwitchListTile(
                    title: Text(t('settings.dynamicColor')),
                    subtitle: const Text('Material You'),
                    value: settings.useDynamicColor,
                    onChanged: (value) =>
                        ref.read(settingsProvider.notifier).setDynamicColor(value),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _SectionLabel(t('settings.gemini')),
            _GeminiCard(settings: settings, t: t),
            const SizedBox(height: 20),
            _SectionLabel(t('settings.data')),
            AppCard(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.ios_share_outlined),
                    title: Text(t('settings.export')),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _openExportDialog(context, ref, locale),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.backup_outlined),
                    title: Text(t('settings.backup')),
                    subtitle: Text(t('settings.backupHint')),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _createBackup(context, ref, locale),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.restore_outlined),
                    title: Text(t('settings.restore')),
                    subtitle: Text(t('settings.restoreHint')),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _restoreBackup(context, ref, locale),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _SectionLabel(t('settings.about')),
            AppCard(
              child: ListTile(
                leading: const Icon(Icons.info_outline),
                title: Text(t('settings.about')),
                subtitle: Text(
                  '${AppConstants.appName} ${t('settings.version')} 1.0.0',
                ),
              ),
            ),
            const SizedBox(height: 20),
            _SectionLabel(t('settings.danger')),
            AppCard(
              color: Theme.of(context).colorScheme.errorContainer.withValues(alpha: 0.5),
              child: ListTile(
                leading: Icon(
                  Icons.delete_forever_outlined,
                  color: Theme.of(context).colorScheme.onErrorContainer,
                ),
                title: Text(
                  t('settings.clearAll'),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onErrorContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _clearAllData(context, ref, locale),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openExportDialog(
    BuildContext context,
    WidgetRef ref,
    String locale,
  ) async {
    String t(String key) => AppStrings.t(key, locale);
    final expenses = ref.read(expenseRepositoryProvider).getAll();
    final categories = ref.read(categoryRepositoryProvider).getAll();
    final categoryNames = {for (final c in categories) c.id: c.name};

    if (expenses.isEmpty) {
      AppDialogs.snack(context, t('expenses.empty'));
      return;
    }

    ExportFormat? format;
    var range = _ExportRange.allTime;
    await showModalBottomSheet(
      context: context,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final selected = _expensesForRange(expenses, range);
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t('export.title'),
                    style: Theme.of(sheetContext)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    t('export.range'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final option in _ExportRange.values)
                        ChoiceChip(
                          label: Text(t(option.key)),
                          selected: range == option,
                          showCheckmark: false,
                          onSelected: (_) =>
                              setSheetState(() => range = option),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${t('expenses.total')}: ${selected.length}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(sheetContext).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () => format = ExportFormat.csv,
                          icon: const Icon(Icons.table_chart_outlined),
                          label: Text(t('export.csv')),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () => format = ExportFormat.excel,
                          icon: const Icon(Icons.grid_on_outlined),
                          label: Text(t('export.excel')),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () => format = ExportFormat.pdf,
                          icon: const Icon(Icons.picture_as_pdf_outlined),
                          label: Text(t('export.pdf')),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (format != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () {
                            Navigator.of(sheetContext).pop();
                            _generateExport(
                              context,
                              ref,
                              locale,
                              format!,
                              _expensesForRange(expenses, range),
                              categoryNames,
                            );
                          },
                          icon: const Icon(Icons.auto_fix_high),
                          label: Text(
                            '${t('export.share')} (${t('export.${format!.name}')})',
                          ),
                        ),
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

  List<Expense> _expensesForRange(List<Expense> expenses, _ExportRange range) {
    final now = DateTime.now();
    switch (range) {
      case _ExportRange.currentMonth:
        final start = DateTime(now.year, now.month, 1);
        return expenses.where((e) => !e.dateTime.isBefore(start)).toList();
      case _ExportRange.last3Months:
        final start = DateTime(now.year, now.month - 2, 1);
        return expenses.where((e) => !e.dateTime.isBefore(start)).toList();
      case _ExportRange.allTime:
        return expenses;
    }
  }

  Future<void> _generateExport(
    BuildContext context,
    WidgetRef ref,
    String locale,
    ExportFormat format,
    List<Expense> expenses,
    Map<String, String> categoryNames,
  ) async {
    String t(String key) => AppStrings.t(key, locale);
    final settings = ref.read(settingsProvider);
    final overlay = ScaffoldMessenger.of(context);
    overlay.showSnackBar(
      SnackBar(content: Text(t('export.generating')), duration: const Duration(seconds: 30)),
    );
    try {
      final file = await ref.read(exportServiceProvider).export(
            expenses: expenses,
            categoryNames: categoryNames,
            settings: settings,
            format: format,
          );
      await SharePlus.instance.share(ShareParams(files: [file]));
      if (context.mounted) {
        overlay.hideCurrentSnackBar();
        AppDialogs.snack(context, t('settings.exportDone'));
      }
    } on ExportException catch (error) {
      if (!context.mounted) return;
      overlay.hideCurrentSnackBar();
      AppDialogs.snack(context, error.message, error: true);
    }
  }

  Future<void> _createBackup(BuildContext context, WidgetRef ref, String locale) async {
    String t(String key) => AppStrings.t(key, locale);
    try {
      final path = await ref.read(backupServiceProvider).createBackup(
            database: ref.read(databaseProvider),
          );
      await SharePlus.instance.share(
        ShareParams(files: [XFile(path, mimeType: 'application/json')]),
      );
      if (!context.mounted) return;
      AppDialogs.snack(context, t('settings.backupDone'));
    } on BackupException catch (error) {
      if (!context.mounted) return;
      AppDialogs.snack(context, error.message, error: true);
    }
  }

  Future<void> _restoreBackup(BuildContext context, WidgetRef ref, String locale) async {
    String t(String key) => AppStrings.t(key, locale);
    const jsonType = XTypeGroup(label: 'JSON', extensions: ['json']);
    final file = await openFile(acceptedTypeGroups: const [jsonType]);
    if (file == null) return;
    if (!context.mounted) return;

    final confirmed = await AppDialogs.confirm(
      context,
      title: t('settings.restoreConfirmTitle'),
      message: t('settings.restoreConfirmMessage'),
      confirmLabel: t('settings.restore'),
      destructive: true,
    );
    if (!confirmed) return;

    try {
      final bytes = await file.readAsBytes();
      final dir = await getTemporaryDirectory();
      final tempFile = File('${dir.path}/restore_${DateTime.now().millisecondsSinceEpoch}.json');
      await tempFile.writeAsBytes(bytes, flush: true);

      final result = await ref.read(backupServiceProvider).restoreBackup(
            filePath: tempFile.path,
            database: ref.read(databaseProvider),
          );

      // Settings were replaced by the backup; refresh the in-memory state.
      ref.read(settingsProvider.notifier).save(ref.read(settingsRepositoryProvider).get());

      if (context.mounted) {
        AppDialogs.snack(
          context,
          '${t('settings.restoreDone')} (${result.expenses} ${t('stats.transactions')})',
        );
      }
    } on BackupException catch (error) {
      if (context.mounted) {
        AppDialogs.snack(context, error.message, error: true);
      }
    }
  }

  Future<void> _clearAllData(BuildContext context, WidgetRef ref, String locale) async {
    String t(String key) => AppStrings.t(key, locale);
    final confirmed = await AppDialogs.confirm(
      context,
      title: t('settings.clearAllTitle'),
      message: t('settings.clearAllMessage'),
      confirmLabel: t('common.delete'),
      destructive: true,
    );
    if (!confirmed) return;

    final database = ref.read(databaseProvider);
    await database.expenses.clear();
    await database.budgets.clear();
    // Re-seed the default categories and account so the app stays usable.
    await ref.read(categoryRepositoryProvider).seedDefaults();
    await ref.read(accountRepositoryProvider).seedDefaults();
    if (context.mounted) {
      AppDialogs.snack(context, t('settings.saved'));
    }
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
      ),
    );
  }
}

class _GeminiCard extends StatelessWidget {
  const _GeminiCard({required this.settings, required this.t});

  final dynamic settings;
  final String Function(String) t;

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, _) {
        final controller = TextEditingController(
          text: settings.geminiApiKey ?? '',
        );
        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.auto_awesome, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      t('settings.gemini'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: settings.hasGeminiKey
                          ? Colors.green.withValues(alpha: 0.15)
                          : Theme.of(context)
                              .colorScheme
                              .errorContainer
                              .withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      settings.hasGeminiKey
                          ? '✓'
                          : t('settings.geminiKeyMissing'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: settings.hasGeminiKey
                            ? Colors.green.shade700
                            : Theme.of(context).colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                obscureText: true,
                onSubmitted: (_) => _saveKey(context, ref, controller),
                decoration: InputDecoration(
                  hintText: 'AIza…',
                  labelText: t('settings.geminiKey'),
                  helperText: t('settings.geminiKeyHint'),
                  prefixIcon: const Icon(Icons.key_outlined, size: 20),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: settings.geminiModel,
                      decoration: InputDecoration(labelText: t('settings.geminiModel')),
                      items: const [
                        DropdownMenuItem(value: 'gemini-2.0-flash', child: Text('gemini-2.0-flash')),
                        DropdownMenuItem(value: 'gemini-1.5-flash', child: Text('gemini-1.5-flash')),
                        DropdownMenuItem(value: 'gemini-2.5-flash', child: Text('gemini-2.5-flash')),
                      ],
                      onChanged: (model) {
                        if (model != null) {
                          ref
                              .read(settingsProvider.notifier)
                              .update((current) => current.copyWith(geminiModel: model));
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: () => _saveKey(context, ref, controller),
                    child: Text(t('common.save')),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _saveKey(BuildContext context, WidgetRef ref, TextEditingController controller) {
    final key = controller.text.trim();
    if (key.isEmpty) {
      ref.read(settingsProvider.notifier).clearGeminiApiKey();
    } else {
      ref.read(settingsProvider.notifier).setGeminiApiKey(key);
    }
  }
}

enum _ExportRange {
  allTime('export.allTime'),
  currentMonth('export.currentMonth'),
  last3Months('export.last3Months');

  const _ExportRange(this.key);

  final String key;
}
