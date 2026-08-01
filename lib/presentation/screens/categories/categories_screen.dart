import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/constants/icon_registry.dart';
import '../../../domain/entities/category.dart';
import '../../providers/app_providers.dart';
import '../../providers/data_providers.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_dialogs.dart';
import '../../widgets/category_avatar.dart';
import '../../widgets/empty_state.dart';

/// CRUD screen for expense categories.
class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  static const List<Color> palette = [
    Color(0xFFEF5350),
    Color(0xFFEC407A),
    Color(0xFFAB47BC),
    Color(0xFF7E57C2),
    Color(0xFF5C6BC0),
    Color(0xFF42A5F5),
    Color(0xFF29B6F6),
    Color(0xFF26A69A),
    Color(0xFF66BB6A),
    Color(0xFF9CCC65),
    Color(0xFFFFCA28),
    Color(0xFFFF7043),
    Color(0xFF8D6E63),
    Color(0xFF90A4AE),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(settingsProvider).locale;
    String t(String key) => AppStrings.t(key, locale);
    final categoriesAsync = ref.watch(categoryListProvider);

    return Scaffold(
      appBar: AppBar(title: Text(t('categories.title'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context, ref, locale),
        icon: const Icon(Icons.add),
        label: Text(t('categories.add')),
      ),
      body: categoriesAsync.isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildList(
              context,
              ref,
              categoriesAsync.valueOrNull ?? const [],
              locale,
              t,
            ),
    );
  }

  Widget _buildList(
    BuildContext context,
    WidgetRef ref,
    List<Category> categories,
    String locale,
    String Function(String) t,
  ) {
    final ordered = [...categories]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    if (ordered.isEmpty) {
      return EmptyState(
        icon: Icons.category_outlined,
        title: t('categories.empty'),
        action: FilledButton.icon(
          onPressed: () => _openEditor(context, ref, locale),
          icon: const Icon(Icons.add),
          label: Text(t('categories.add')),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      itemCount: ordered.length,
      itemBuilder: (context, index) {
        final category = ordered[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            onTap: () => _openEditor(context, ref, locale, category: category),
            child: Row(
              children: [
                CategoryAvatar(
                  iconKey: category.iconKey,
                  colorValue: category.colorValue,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    category.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                if (category.isDefault)
                  Tooltip(
                    message: 'Default',
                    child: Icon(
                      Icons.verified_outlined,
                      size: 18,
                      color: Theme.of(context).colorScheme.outline,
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
    Category? category,
  }) async {
    final result = await showModalBottomSheet<CategoryEditorResult>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _CategoryEditorSheet(
        category: category,
        palette: palette,
        locale: locale,
      ),
    );
    if (result == null) return;

    final repository = ref.read(categoryRepositoryProvider);
    if (result.delete) {
      final category = result.category;
      if (category != null && !category.isDefault) {
        await repository.delete(category.id);
      }
      return;
    }
    final saved = result.category;
    if (saved != null) {
      await repository.save(saved);
    }
  }
}

/// The result of closing the category editor.
class CategoryEditorResult {
  const CategoryEditorResult.save(Category this.category) : delete = false;

  const CategoryEditorResult.delete(Category this.category) : delete = true;

  /// The category to save (when not deleted).
  final Category? category;

  /// Whether the user chose to delete the category.
  final bool delete;
}

class _CategoryEditorSheet extends StatefulWidget {
  const _CategoryEditorSheet({
    required this.category,
    required this.palette,
    required this.locale,
  });

  final Category? category;
  final List<Color> palette;
  final String locale;

  @override
  State<_CategoryEditorSheet> createState() => _CategoryEditorSheetState();
}

class _CategoryEditorSheetState extends State<_CategoryEditorSheet> {
  late final TextEditingController _nameController;
  late String _iconKey;
  late int _colorValue;
  late final Category _draft;

  static const List<String> _iconKeys = [
    'restaurant', 'coffee', 'fastfood', 'food_other', 'transport', 'car',
    'taxi', 'fuel', 'flight', 'shopping', 'shopping_cart', 'shopping_basket',
    'clothing', 'health', 'medical', 'fitness', 'bills', 'utilities', 'home',
    'phone', 'internet', 'entertainment', 'music', 'gamepad', 'tv', 'education',
    'book', 'travel', 'beach', 'salary', 'work', 'investment', 'chart', 'gift',
    'celebration', 'wallet', 'bank', 'credit_card', 'savings', 'cash', 'sports',
    'pets', 'tools', 'mail', 'laundry', 'hair', 'car_repair', 'donation',
    'insurance', 'tax', 'subscription', 'parking', 'category',
  ];

  @override
  void initState() {
    super.initState();
    _draft = widget.category ?? Category(id: '', name: '', createdAt: DateTime.now());
    _nameController = TextEditingController(text: _draft.name);
    _iconKey = _draft.iconKey;
    _colorValue = _draft.colorValue;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String t(String key) => AppStrings.t(key, widget.locale);
    final scheme = Theme.of(context).colorScheme;
    final isEdit = widget.category != null;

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
              isEdit ? t('categories.edit') : t('categories.add'),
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
              decoration: InputDecoration(labelText: t('categories.name')),
            ),
            const SizedBox(height: 20),
            Text(
              t('categories.icon'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 96,
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 8,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemCount: _iconKeys.length,
                itemBuilder: (context, index) {
                  final key = _iconKeys[index];
                  final selected = key == _iconKey;
                  return InkWell(
                    onTap: () => setState(() => _iconKey = key),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      decoration: BoxDecoration(
                        color: selected
                            ? scheme.primaryContainer
                            : scheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        IconRegistry.resolve(key),
                        size: 20,
                        color: selected
                            ? scheme.onPrimaryContainer
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  );
                },
              ),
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
                if (isEdit && widget.category != null && !widget.category!.isDefault)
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
    Navigator.of(context).pop(
      CategoryEditorResult.save(
        _draft.copyWith(name: name, iconKey: _iconKey, colorValue: _colorValue),
      ),
    );
  }

  Future<void> _delete(BuildContext context) async {
    String t(String key) => AppStrings.t(key, widget.locale);
    final confirmed = await AppDialogs.confirm(
      context,
      title: t('categories.deleteTitle'),
      message: t('categories.deleteMessage'),
      confirmLabel: t('common.delete'),
      destructive: true,
    );
    if (confirmed) {
      if (!context.mounted) return;
      Navigator.of(context).pop(CategoryEditorResult.delete(_draft));
    }
  }
}
