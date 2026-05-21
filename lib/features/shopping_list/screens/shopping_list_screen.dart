import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../features/products/providers/products_provider.dart';
import '../../../features/products/providers/categories_provider.dart';
import '../../../core/database/database_provider.dart';

class ShoppingListScreen extends ConsumerWidget {
  const ShoppingListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lowStock = ref.watch(lowStockProductsProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final catMap = {
      for (final c in categoriesAsync.valueOrNull ?? []) c.id: c.name,
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Shopping List')),
      body: lowStock.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle_outline,
                      size: 64, color: Colors.green.shade400),
                  const SizedBox(height: 12),
                  Text(
                    'All items are well stocked!',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: lowStock.length,
              itemBuilder: (_, i) {
                final p = lowStock[i];
                final deficit = (p.threshold - p.quantity + 1).clamp(1, 9999);
                return Card(
                  color: kLowStockBg,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: kLowStockBorder, width: 1.2),
                  ),
                  child: ListTile(
                    leading: const Icon(Icons.warning_amber,
                        color: kLowStockBorder),
                    title: Text(p.name,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      '${catMap[p.categoryId] ?? 'Other'} · has ${p.quantity} ${p.unit}, '
                      'min ${p.threshold} · need ~$deficit more',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline),
                          tooltip: 'Add one',
                          onPressed: () async {
                            final db = ref.read(appDatabaseProvider);
                            await db.productsDao
                                .updateQuantity(p.id, p.quantity + 1);
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          tooltip: 'Edit',
                          onPressed: () =>
                              context.push('/product/${p.id}/edit'),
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
