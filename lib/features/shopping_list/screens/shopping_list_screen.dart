import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../features/products/providers/products_provider.dart';
import '../../../features/products/providers/categories_provider.dart';
import '../providers/shopping_list_providers.dart';

class ShoppingListScreen extends ConsumerWidget {
  const ShoppingListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lowStock = ref.watch(lowStockProductsProvider);
    final excluded = ref.watch(excludedProductsProvider);
    final manual = ref.watch(manualShoppingProvider);
    final catMap = <int, String>{
      for (final c in ref.watch(categoriesProvider).valueOrNull ?? [])
        c.id: c.name,
    };

    final active = lowStock.where((p) => !excluded.contains(p.id)).toList();
    final excludedItems =
        lowStock.where((p) => excluded.contains(p.id)).toList();
    final isEmpty = active.isEmpty && excludedItems.isEmpty && manual.isEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Shopping List'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            tooltip: 'Share list',
            onPressed: active.isEmpty && manual.isEmpty
                ? null
                : () => _share(active, manual),
          ),
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add item',
            onPressed: () => _showAddDialog(context, ref),
          ),
        ],
      ),
      body: isEmpty
          ? _EmptyState(hasExcluded: false)
          : ListView(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
              children: [
                // ── Active low-stock items ─────────────────────────────────
                if (active.isNotEmpty) ...[
                  _SectionHeader('Low Stock'),
                  for (final p in active)
                    _InventoryItem(
                      product: p,
                      categoryName: catMap[p.categoryId] ?? 'Other',
                      onBought: () => _showBoughtDialog(context, ref, p),
                      onExclude: () =>
                          ref.read(excludedProductsProvider.notifier).exclude(p.id),
                    ),
                ],

                // ── Manual items ───────────────────────────────────────────
                if (manual.isNotEmpty) ...[
                  _SectionHeader('Added manually'),
                  for (final item in manual)
                    _ManualItem(
                      item: item,
                      onDone: () =>
                          ref.read(manualShoppingProvider.notifier).remove(item.id),
                    ),
                ],

                // ── Excluded items (collapsible) ───────────────────────────
                if (excludedItems.isNotEmpty)
                  _ExcludedSection(
                    items: excludedItems,
                    catMap: catMap,
                    onRestore: (id) =>
                        ref.read(excludedProductsProvider.notifier).restore(id),
                  ),

                // Empty active but has excluded
                if (active.isEmpty && manual.isEmpty && excludedItems.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: Center(
                      child: Text(
                        'All active items are excluded or restocked.',
                        style:
                            TextStyle(color: Theme.of(context).colorScheme.outline),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  Future<void> _showAddDialog(BuildContext context, WidgetRef ref) async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add to shopping list'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'Item name'),
          textCapitalization: TextCapitalization.words,
          autofocus: true,
          onSubmitted: (v) => Navigator.of(ctx).pop(v.trim()),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    ref.read(manualShoppingProvider.notifier).add(name);
  }

  Future<void> _share(
      List<Product> active, List<ManualShoppingItem> manual) async {
    final buf = StringBuffer('🛒 Shopping List\n');

    if (active.isNotEmpty) {
      buf.writeln('\nLow Stock:');
      for (final p in active) {
        buf.writeln('• ${p.name}  (have ${p.quantity} ${p.unit}, min ${p.threshold})');
      }
    }
    if (manual.isNotEmpty) {
      buf.writeln('\nTo Buy:');
      for (final m in manual) {
        buf.writeln('• ${m.name}');
      }
    }

    await Share.share(buf.toString().trim());
  }
}

// ── Bought dialog (called from _InventoryItem) ────────────────────────────────

Future<void> _showBoughtDialog(
    BuildContext context, WidgetRef ref, Product product) async {
  final ctrl = TextEditingController(text: '1');
  final purchased = await showDialog<int>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Bought — ${product.name}'),
      content: TextField(
        controller: ctrl,
        decoration: InputDecoration(
          labelText: 'How many did you buy?',
          suffixText: product.unit,
          helperText: 'Currently have ${product.quantity} ${product.unit}',
        ),
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        autofocus: true,
        onSubmitted: (v) => Navigator.of(ctx).pop(int.tryParse(v)),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel')),
        FilledButton(
          onPressed: () =>
              Navigator.of(ctx).pop(int.tryParse(ctrl.text) ?? 1),
          child: const Text('Add'),
        ),
      ],
    ),
  );
  if (purchased == null || purchased <= 0) return;
  final db = ref.read(appDatabaseProvider);
  await db.productsDao.updateAfterPurchase(product.id, product.quantity + purchased);
}

// ── Widgets ───────────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _InventoryItem extends StatelessWidget {
  final Product product;
  final String categoryName;
  final VoidCallback onBought;
  final VoidCallback onExclude;

  const _InventoryItem({
    required this.product,
    required this.categoryName,
    required this.onBought,
    required this.onExclude,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final deficit = (product.threshold - product.quantity + 1).clamp(1, 9999);
    return Card(
      color: isDark ? kLowStockBgDark : kLowStockBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: kLowStockBorder, width: 1.2),
      ),
      margin: const EdgeInsets.only(bottom: 6),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
        child: Row(
          children: [
            const Icon(Icons.warning_amber, color: kLowStockBorder, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(
                    '$categoryName · ${product.quantity}/${product.threshold} ${product.unit} · need ~$deficit',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            TextButton.icon(
              icon: const Icon(Icons.check, size: 16),
              label: const Text('Bought'),
              onPressed: onBought,
            ),
            IconButton(
              icon: const Icon(Icons.snooze, size: 20),
              tooltip: 'Exclude for now',
              onPressed: onExclude,
            ),
          ],
        ),
      ),
    );
  }
}

class _ManualItem extends StatelessWidget {
  final ManualShoppingItem item;
  final VoidCallback onDone;

  const _ManualItem({required this.item, required this.onDone});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      child: ListTile(
        leading: const Icon(Icons.shopping_bag_outlined),
        title: Text(item.name),
        trailing: TextButton(onPressed: onDone, child: const Text('Done')),
      ),
    );
  }
}

class _ExcludedSection extends StatefulWidget {
  final List<Product> items;
  final Map<int, String> catMap;
  final void Function(int) onRestore;

  const _ExcludedSection({
    required this.items,
    required this.catMap,
    required this.onRestore,
  });

  @override
  State<_ExcludedSection> createState() => _ExcludedSectionState();
}

class _ExcludedSectionState extends State<_ExcludedSection> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => setState(() => _expanded = !_expanded),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
            child: Row(
              children: [
                Text(
                  'Excluded (${widget.items.length})',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: Theme.of(context).colorScheme.outline,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(width: 4),
                Icon(
                  _expanded ? Icons.expand_less : Icons.expand_more,
                  size: 18,
                  color: Theme.of(context).colorScheme.outline,
                ),
              ],
            ),
          ),
        ),
        if (_expanded)
          for (final p in widget.items)
            Card(
              margin: const EdgeInsets.only(bottom: 6),
              child: ListTile(
                leading: Icon(Icons.snooze,
                    color: Theme.of(context).colorScheme.outline),
                title: Text(p.name,
                    style: TextStyle(
                        color: Theme.of(context).colorScheme.outline)),
                subtitle: Text(
                    '${widget.catMap[p.categoryId] ?? 'Other'} · ${p.quantity}/${p.threshold} ${p.unit}'),
                trailing: TextButton(
                  onPressed: () => widget.onRestore(p.id),
                  child: const Text('Restore'),
                ),
              ),
            ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  final bool hasExcluded;
  const _EmptyState({required this.hasExcluded});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle_outline,
              size: 64, color: Colors.green.shade400),
          const SizedBox(height: 12),
          Text(
            'All items are well stocked!',
            style: TextStyle(color: Theme.of(context).colorScheme.outline),
          ),
        ],
      ),
    );
  }
}
