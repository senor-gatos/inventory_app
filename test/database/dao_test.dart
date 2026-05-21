import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart' show Value;
import 'package:inventory_app/core/database/app_database.dart';

AppDatabase _makeDb() => AppDatabase.forTesting(NativeDatabase.memory());

void main() {
  group('CategoriesDao', () {
    late AppDatabase db;

    setUp(() => db = _makeDb());
    tearDown(() => db.close());

    test('insert and fetch all', () async {
      await db.categoriesDao.insert(
        const CategoriesCompanion(
          name: Value('Food'),
          colorValue: Value(0xFF2E7D32),
          iconCode: Value(0xe25c),
        ),
      );
      final cats = await db.categoriesDao.getAll();
      expect(cats.length, 1);
      expect(cats.first.name, 'Food');
    });

    test('updateCategory changes name', () async {
      final id = await db.categoriesDao.insert(
        const CategoriesCompanion(
          name: Value('Old'),
          colorValue: Value(0xFF000000),
          iconCode: Value(0xe574),
        ),
      );
      await db.categoriesDao.updateCategory(
        CategoriesCompanion(
          id: Value(id),
          name: const Value('New'),
          colorValue: const Value(0xFF000000),
          iconCode: const Value(0xe574),
        ),
      );
      final cats = await db.categoriesDao.getAll();
      expect(cats.first.name, 'New');
    });

    test('deleteById removes category', () async {
      final id = await db.categoriesDao.insert(
        const CategoriesCompanion(
          name: Value('Temp'),
          colorValue: Value(0xFF000000),
          iconCode: Value(0xe574),
        ),
      );
      await db.categoriesDao.deleteById(id);
      final cats = await db.categoriesDao.getAll();
      expect(cats, isEmpty);
    });

    test('watchAll emits updated list on insert', () async {
      final stream = db.categoriesDao.watchAll();
      // emitsThrough doesn't care about preceding events (e.g. initial empty emit)
      final future = expectLater(stream, emitsThrough(hasLength(1)));
      await db.categoriesDao.insert(
        const CategoriesCompanion(
          name: Value('Beverages'),
          colorValue: Value(0xFF1565C0),
          iconCode: Value(0xe25c),
        ),
      );
      await future;
    });
  });

  group('ProductsDao', () {
    late AppDatabase db;
    late int catId;

    setUp(() async {
      db = _makeDb();
      catId = await db.categoriesDao.insert(
        const CategoriesCompanion(
          name: Value('Other'),
          colorValue: Value(0xFF6D4C41),
          iconCode: Value(0xe574),
        ),
      );
    });
    tearDown(() => db.close());

    ProductsCompanion makeProduct({
      String name = 'Milk',
      String? barcode,
      int quantity = 4,
      int threshold = 2,
    }) =>
        ProductsCompanion(
          name: Value(name),
          barcode: Value(barcode),
          categoryId: Value(catId),
          quantity: Value(quantity),
          threshold: Value(threshold),
          unit: const Value('units'),
          createdAt: Value(DateTime.now()),
          updatedAt: Value(DateTime.now()),
        );

    test('insert and fetch all', () async {
      await db.productsDao.insertProduct(makeProduct());
      final products = await db.productsDao.getAll();
      expect(products.length, 1);
      expect(products.first.name, 'Milk');
    });

    test('getByBarcode finds existing product', () async {
      await db.productsDao.insertProduct(makeProduct(barcode: '1234567890'));
      final found = await db.productsDao.getByBarcode('1234567890');
      expect(found, isNotNull);
      expect(found!.name, 'Milk');
    });

    test('getByBarcode returns null for unknown barcode', () async {
      final found = await db.productsDao.getByBarcode('9999999999');
      expect(found, isNull);
    });

    test('getByName is case-insensitive', () async {
      await db.productsDao.insertProduct(makeProduct(name: 'Orange Juice'));
      final found = await db.productsDao.getByName('orange juice');
      expect(found, isNotNull);
      expect(found!.name, 'Orange Juice');
    });

    test('getByName returns null for unknown name', () async {
      final found = await db.productsDao.getByName('Unknown Product');
      expect(found, isNull);
    });

    test('updateQuantity changes quantity only', () async {
      final id = await db.productsDao.insertProduct(makeProduct(quantity: 10));
      await db.productsDao.updateQuantity(id, 3);
      final all = await db.productsDao.getAll();
      expect(all.first.quantity, 3);
      expect(all.first.name, 'Milk'); // unchanged
    });

    test('updateProduct updates all fields', () async {
      final id = await db.productsDao.insertProduct(makeProduct());
      await db.productsDao.updateProduct(
        ProductsCompanion(
          id: Value(id),
          name: const Value('Oat Milk'),
          barcode: const Value.absent(),
          categoryId: Value(catId),
          quantity: const Value(8),
          threshold: const Value(3),
          unit: const Value('L'),
          updatedAt: Value(DateTime.now()),
        ),
      );
      final all = await db.productsDao.getAll();
      expect(all.first.name, 'Oat Milk');
      expect(all.first.quantity, 8);
      expect(all.first.unit, 'L');
    });

    test('deleteById removes product', () async {
      final id = await db.productsDao.insertProduct(makeProduct());
      await db.productsDao.deleteById(id);
      final all = await db.productsDao.getAll();
      expect(all, isEmpty);
    });

    // ── Date fields ──────────────────────────────────────────────────────────

    test('expirationDate persists when set on insert', () async {
      final expiry = DateTime(2027, 6, 15);
      await db.productsDao.insertProduct(
        makeProduct().copyWith(expirationDate: Value(expiry)),
      );
      final p = (await db.productsDao.getAll()).first;
      expect(p.expirationDate, isNotNull);
      expect(p.expirationDate!.year, 2027);
      expect(p.expirationDate!.month, 6);
      expect(p.expirationDate!.day, 15);
    });

    test('expirationDate is null when not provided', () async {
      await db.productsDao.insertProduct(makeProduct());
      final p = (await db.productsDao.getAll()).first;
      expect(p.expirationDate, isNull);
    });

    test('updateProduct can set expirationDate on an existing product', () async {
      final id = await db.productsDao.insertProduct(makeProduct());
      final expiry = DateTime(2026, 12, 31);
      await db.productsDao.updateProduct(
        ProductsCompanion(
          id: Value(id),
          expirationDate: Value(expiry),
          updatedAt: Value(DateTime.now()),
        ),
      );
      final p = (await db.productsDao.getAll()).first;
      expect(p.expirationDate, isNotNull);
      expect(p.expirationDate!.year, 2026);
    });

    test('updateProduct can clear expirationDate to null', () async {
      final expiry = DateTime(2026, 1, 1);
      final id = await db.productsDao.insertProduct(
        makeProduct().copyWith(expirationDate: Value(expiry)),
      );
      await db.productsDao.updateProduct(
        ProductsCompanion(
          id: Value(id),
          expirationDate: const Value(null),
          updatedAt: Value(DateTime.now()),
        ),
      );
      final p = (await db.productsDao.getAll()).first;
      expect(p.expirationDate, isNull);
    });

    test('purchasedAt is null on a freshly inserted product', () async {
      await db.productsDao.insertProduct(makeProduct());
      final p = (await db.productsDao.getAll()).first;
      expect(p.purchasedAt, isNull);
    });

    test('updateAfterPurchase sets quantity and stamps purchasedAt', () async {
      final id = await db.productsDao.insertProduct(makeProduct(quantity: 1));
      await db.productsDao.updateAfterPurchase(id, 6);
      final p = (await db.productsDao.getAll()).first;
      expect(p.quantity, 6);
      expect(p.purchasedAt, isNotNull);
    });

    test('updateAfterPurchase preserves expirationDate', () async {
      final expiry = DateTime(2028, 3, 20);
      final id = await db.productsDao.insertProduct(
        makeProduct().copyWith(expirationDate: Value(expiry)),
      );
      await db.productsDao.updateAfterPurchase(id, 10);
      final p = (await db.productsDao.getAll()).first;
      expect(p.expirationDate?.year, 2028);
    });

    test('multiple products, watchAll streams them', () async {
      final stream = db.productsDao.watchAll();
      final future = expectLater(stream, emitsThrough(hasLength(2)));
      await db.productsDao.insertProduct(makeProduct(name: 'Bread'));
      await db.productsDao.insertProduct(makeProduct(name: 'Butter'));
      await future;
    });
  });
}
