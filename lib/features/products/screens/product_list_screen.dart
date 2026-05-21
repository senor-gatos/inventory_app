import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../providers/products_provider.dart';
import '../providers/categories_provider.dart';
import '../providers/filter_providers.dart';
import '../providers/sort_provider.dart';
import '../widgets/product_card.dart';
import '../widgets/category_filter_bar.dart';

class ProductListScreen extends ConsumerWidget {
  const ProductListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(productsProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final selectedCat = ref.watch(selectedCategoryProvider);
    final query = ref.watch(searchQueryProvider);
    final sort = ref.watch(sortOptionProvider);
    final groupBy = ref.watch(groupByProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventory'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sort),
            tooltip: 'Sort & Group',
            onPressed: () => _showSortSheet(context, ref, sort, groupBy),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(96),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search products…',
                    prefixIcon: Icon(Icons.search),
                    isDense: true,
                  ),
                  onChanged: (v) =>
                      ref.read(searchQueryProvider.notifier).update(v),
                ),
              ),
              categoriesAsync.when(
                data: (cats) => CategoryFilterBar(categories: cats),
                loading: () => const SizedBox(height: 40),
                error: (_, _) => const SizedBox(height: 40),
              ),
              const SizedBox(height: 6),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/product/add'),
        tooltip: 'Add product',
        child: const Icon(Icons.add),
      ),
      body: productsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (products) {
          final categories = categoriesAsync.valueOrNull ?? [];
          final catMap = {for (final c in categories) c.id: c.name};

          var filtered = List<Product>.from(products);
          if (selectedCat != null) {
            filtered = filtered.where((p) => p.categoryId == selectedCat).toList();
          }
          if (query.isNotEmpty) {
            final lower = query.toLowerCase();
            filtered = filtered
                .where((p) => p.name.toLowerCase().contains(lower))
                .toList();
          }

          _applySort(filtered, sort);

          if (filtered.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.inventory_2_outlined,
                      size: 64, color: Colors.grey.shade400),
                  const SizedBox(height: 12),
                  Text(
                    products.isEmpty
                        ? 'No products yet.\nTap + to add one!'
                        : 'No products match your filter.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ],
              ),
            );
          }

          if (groupBy == GroupBy.category) {
            return _GroupedList(
              products: filtered,
              catMap: catMap,
              ref: ref,
            );
          }

          return _FlatList(products: filtered, catMap: catMap, ref: ref);
        },
      ),
    );
  }

  void _applySort(List<Product> list, SortOption sort) {
    list.sort((a, b) {
      switch (sort) {
        case SortOption.lowStockFirst:
          final aLow = a.quantity <= a.threshold ? 0 : 1;
          final bLow = b.quantity <= b.threshold ? 0 : 1;
          if (aLow != bLow) return aLow - bLow;
          return a.name.compareTo(b.name);
        case SortOption.nameAsc:
          return a.name.compareTo(b.name);
        case SortOption.nameDesc:
          return b.name.compareTo(a.name);
        case SortOption.qtyAsc:
          return a.quantity.compareTo(b.quantity);
        case SortOption.qtyDesc:
          return b.quantity.compareTo(a.quantity);
      }
    });
  }

  void _showSortSheet(
      BuildContext context, WidgetRef ref, SortOption sort, GroupBy groupBy) {
    showModalBottomSheet(
      context: context,
      builder: (_) => _SortGroupSheet(sort: sort, groupBy: groupBy, ref: ref),
    );
  }
}

// ── Flat list with swipe-to-delete ───────────────────────────────────────────

class _FlatList extends StatelessWidget {
  final List<Product> products;
  final Map<int, String> catMap;
  final WidgetRef ref;

  const _FlatList(
      {required this.products, required this.catMap, required this.ref});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 80),
      itemCount: products.length,
      itemBuilder: (_, i) => _DismissibleCard(
        product: products[i],
        categoryName: catMap[products[i].categoryId] ?? 'Other',
        ref: ref,
      ),
    );
  }
}

// ── Grouped list with category headers ───────────────────────────────────────

class _GroupedList extends StatelessWidget {
  final List<Product> products;
  final Map<int, String> catMap;
  final WidgetRef ref;

  const _GroupedList(
      {required this.products, required this.catMap, required this.ref});

  @override
  Widget build(BuildContext context) {
    // Build ordered sections preserving the already-sorted product order
    final sections = <String, List<Product>>{};
    for (final p in products) {
      final cat = catMap[p.categoryId] ?? 'Other';
      (sections[cat] ??= []).add(p);
    }

    final items = <Object>[]; // String = header, Product = card
    for (final entry in sections.entries) {
      items.add(entry.key);
      items.addAll(entry.value);
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 80),
      itemCount: items.length,
      itemBuilder: (_, i) {
        final item = items[i];
        if (item is String) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
            child: Text(
              item,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          );
        }
        final p = item as Product;
        return _DismissibleCard(
          product: p,
          categoryName: catMap[p.categoryId] ?? 'Other',
          ref: ref,
        );
      },
    );
  }
}

// ── Swipe-to-delete wrapper ───────────────────────────────────────────────────

class _DismissibleCard extends StatelessWidget {
  final Product product;
  final String categoryName;
  final WidgetRef ref;

  const _DismissibleCard({
    required this.product,
    required this.categoryName,
    required this.ref,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Dismissible(
        key: ValueKey(product.id),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          decoration: BoxDecoration(
            color: Colors.red.shade700,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.delete_outline, color: Colors.white, size: 28),
        ),
        confirmDismiss: (_) => _confirm(context),
        onDismissed: (_) async {
          final db = ref.read(appDatabaseProvider);
          await db.productsDao.deleteById(product.id);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('"${product.name}" deleted')),
            );
          }
        },
        child: ProductCard(product: product, categoryName: categoryName),
      ),
    );
  }

  Future<bool> _confirm(BuildContext context) async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Delete product?'),
            content: Text('Remove "${product.name}" from your inventory?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                style: FilledButton.styleFrom(backgroundColor: Colors.red),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;
  }
}

// ── Sort & Group bottom sheet ─────────────────────────────────────────────────

class _SortGroupSheet extends StatelessWidget {
  final SortOption sort;
  final GroupBy groupBy;
  final WidgetRef ref;

  const _SortGroupSheet(
      {required this.sort, required this.groupBy, required this.ref});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Sort by',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                    )),
            const SizedBox(height: 4),
            ..._sortOptions.map((entry) => ListTile(
                  dense: true,
                  title: Text(entry.value),
                  leading: Icon(
                    sort == entry.key
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: sort == entry.key
                        ? Theme.of(context).colorScheme.primary
                        : null,
                  ),
                  onTap: () {
                    ref.read(sortOptionProvider.notifier).state = entry.key;
                    Navigator.of(context).pop();
                  },
                )),
            const Divider(),
            SwitchListTile(
              dense: true,
              title: const Text('Group by category'),
              value: groupBy == GroupBy.category,
              onChanged: (v) {
                ref.read(groupByProvider.notifier).state =
                    v ? GroupBy.category : GroupBy.none;
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      ),
    );
  }

  static const _sortOptions = [
    MapEntry(SortOption.lowStockFirst, 'Low stock first'),
    MapEntry(SortOption.nameAsc,       'Name A → Z'),
    MapEntry(SortOption.nameDesc,      'Name Z → A'),
    MapEntry(SortOption.qtyAsc,        'Quantity low → high'),
    MapEntry(SortOption.qtyDesc,       'Quantity high → low'),
  ];
}
