import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';

part 'products_provider.g.dart';

@riverpod
Stream<List<Product>> products(Ref ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.productsDao.watchAll();
}

@riverpod
List<Product> lowStockProducts(Ref ref) {
  final all = ref.watch(productsProvider).valueOrNull ?? [];
  return all.where((p) => p.quantity <= p.threshold).toList();
}
