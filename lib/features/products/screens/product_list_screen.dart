import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/products_provider.dart';
import '../providers/categories_provider.dart';
import '../providers/filter_providers.dart';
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventory'),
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

          var filtered = products;
          if (selectedCat != null) {
            filtered = filtered.where((p) => p.categoryId == selectedCat).toList();
          }
          if (query.isNotEmpty) {
            final lower = query.toLowerCase();
            filtered = filtered
                .where((p) => p.name.toLowerCase().contains(lower))
                .toList();
          }

          // Sort: low-stock first, then alphabetical
          filtered.sort((a, b) {
            final aLow = a.quantity <= a.threshold ? 0 : 1;
            final bLow = b.quantity <= b.threshold ? 0 : 1;
            if (aLow != bLow) return aLow - bLow;
            return a.name.compareTo(b.name);
          });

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

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 80),
            itemCount: filtered.length,
            itemBuilder: (_, i) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: ProductCard(
                product: filtered[i],
                categoryName: catMap[filtered[i].categoryId] ?? 'Other',
              ),
            ),
          );
        },
      ),
    );
  }
}
