import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../features/products/providers/categories_provider.dart';
import '../widgets/category_form_dialog.dart';

class ManageCategoriesScreen extends ConsumerWidget {
  const ManageCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(categoriesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Manage Categories')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showDialog(context, ref, null),
        child: const Icon(Icons.add),
      ),
      body: categoriesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (categories) => ListView.builder(
          itemCount: categories.length,
          itemBuilder: (_, i) {
            final cat = categories[i];
            return ListTile(
              leading: CircleAvatar(
                backgroundColor: Color(cat.colorValue),
                child: Icon(
                  IconData(cat.iconCode, fontFamily: 'MaterialIcons'),
                  color: Colors.white,
                  size: 18,
                ),
              ),
              title: Text(cat.name),
              subtitle: cat.isDefault ? const Text('Default') : null,
              trailing: cat.isDefault
                  ? null
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _showDialog(context, ref, cat),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline),
                          color: Colors.red,
                          onPressed: () => _confirmDelete(context, ref, cat.id),
                        ),
                      ],
                    ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _showDialog(BuildContext context, WidgetRef ref, dynamic existing) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => CategoryFormDialog(existing: existing),
    );
    if (result == null) return;
    final db = ref.read(appDatabaseProvider);
    if (existing == null) {
      await db.categoriesDao.insert(
        CategoriesCompanion(
          name: Value(result['name'] as String),
          colorValue: Value(result['colorValue'] as int),
          iconCode: Value(result['iconCode'] as int),
        ),
      );
    } else {
      await db.categoriesDao.updateCategory(
        CategoriesCompanion(
          id: Value(existing.id as int),
          name: Value(result['name'] as String),
          colorValue: Value(result['colorValue'] as int),
          iconCode: Value(result['iconCode'] as int),
        ),
      );
    }
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, int id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete category?'),
        content: const Text(
            'Products in this category will be moved to "Other".'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final db = ref.read(appDatabaseProvider);

    // Reassign products to "Other" before deleting
    final other = (await db.categoriesDao.getAll())
        .where((c) => c.name == 'Other')
        .firstOrNull;
    if (other != null) {
      final products = await db.productsDao.getAll();
      for (final p in products.where((p) => p.categoryId == id)) {
        await db.productsDao.updateProduct(
          ProductsCompanion(
            id: Value(p.id),
            categoryId: Value(other.id),
            updatedAt: Value(DateTime.now()),
          ),
        );
      }
    }
    await db.categoriesDao.deleteById(id);
  }
}
