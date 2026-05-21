import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/products_table.dart';

part 'products_dao.g.dart';

@DriftAccessor(tables: [Products])
class ProductsDao extends DatabaseAccessor<AppDatabase>
    with _$ProductsDaoMixin {
  ProductsDao(super.db);

  Stream<List<Product>> watchAll() => select(products).watch();

  Future<List<Product>> getAll() => select(products).get();

  Future<Product?> getByBarcode(String barcode) =>
      (select(products)..where((t) => t.barcode.equals(barcode)))
          .getSingleOrNull();

  Future<Product?> getByName(String name) =>
      (select(products)
            ..where((t) => t.name.lower().equals(name.toLowerCase())))
          .getSingleOrNull();

  Future<int> insertProduct(ProductsCompanion entry) =>
      into(products).insert(entry);

  Future<void> updateProduct(ProductsCompanion entry) =>
      (update(products)..where((t) => t.id.equals(entry.id.value))).write(entry);

  Future<void> updateQuantity(int id, int quantity) =>
      (update(products)..where((t) => t.id.equals(id))).write(
        ProductsCompanion(
          quantity: Value(quantity),
          updatedAt: Value(DateTime.now()),
        ),
      );

  Future<void> updateAfterPurchase(int id, int quantity) =>
      (update(products)..where((t) => t.id.equals(id))).write(
        ProductsCompanion(
          quantity: Value(quantity),
          purchasedAt: Value(DateTime.now()),
          updatedAt: Value(DateTime.now()),
        ),
      );

  Future<int> deleteById(int id) =>
      (delete(products)..where((t) => t.id.equals(id))).go();

  Future<int> insertOrIgnoreByBarcode(ProductsCompanion entry) =>
      into(products).insert(entry, mode: InsertMode.insertOrIgnore);
}
