import 'dart:io';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_app/core/database/app_database.dart';
import 'package:inventory_app/core/services/data_transfer_service.dart';

AppDatabase _makeDb() => AppDatabase.forTesting(NativeDatabase.memory());

Future<int> _addCategory(AppDatabase db, String name) =>
    db.categoriesDao.insert(
      CategoriesCompanion(
        name: Value(name),
        colorValue: const Value(0xFF000000),
        iconCode: const Value(0xe574),
      ),
    );

Future<int> _addProduct(
  AppDatabase db, {
  required int catId,
  required String name,
  String? barcode,
  int quantity = 5,
  int threshold = 2,
}) =>
    db.productsDao.insertProduct(
      ProductsCompanion(
        name: Value(name),
        barcode: Value(barcode),
        categoryId: Value(catId),
        quantity: Value(quantity),
        threshold: Value(threshold),
        unit: const Value('units'),
        createdAt: Value(DateTime.now()),
        updatedAt: Value(DateTime.now()),
      ),
    );

void main() {
  group('DataTransferService.buildCsv', () {
    test('header row is always present', () {
      final csv = DataTransferService.buildCsv([], {});
      expect(csv, contains('name,barcode,category,quantity,threshold,unit'));
    });

    test('each product becomes a row', () async {
      final db = _makeDb();
      final catId = await _addCategory(db, 'Food & Drink');
      await _addProduct(db, catId: catId, name: 'Milk', barcode: '111', quantity: 3, threshold: 1);
      await _addProduct(db, catId: catId, name: 'Bread', quantity: 2, threshold: 2);

      final products = await db.productsDao.getAll();
      final csv = DataTransferService.buildCsv(products, {catId: 'Food & Drink'});

      expect(csv, contains('Milk'));
      expect(csv, contains('111'));
      expect(csv, contains('Bread'));
      expect(csv, contains('Food & Drink'));
      await db.close();
    });

    test('empty barcode is written as empty string', () async {
      final db = _makeDb();
      final catId = await _addCategory(db, 'Other');
      await _addProduct(db, catId: catId, name: 'Widget');

      final products = await db.productsDao.getAll();
      final csv = DataTransferService.buildCsv(products, {catId: 'Other'});

      // Row format: name,,category,qty,threshold,unit
      expect(csv, contains('Widget,,Other'));
      await db.close();
    });
  });

  group('DataTransferService.importCsv', () {
    late AppDatabase db;
    late DataTransferService service;
    late int catId;
    late Directory tempDir;

    setUp(() async {
      db = _makeDb();
      service = DataTransferService(db);
      catId = await _addCategory(db, 'Other');
      tempDir = await Directory.systemTemp.createTemp('inv_test_');
    });

    tearDown(() async {
      await db.close();
      await tempDir.delete(recursive: true);
    });

    Future<File> writeCsv(String content) async {
      final file = File('${tempDir.path}/test.csv');
      await file.writeAsString(content);
      return file;
    }

    test('imports new products from CSV', () async {
      final file = await writeCsv(
        'name,barcode,category,quantity,threshold,unit\n'
        'Olive Oil,5010,Other,3,1,units\n'
        'Pasta,5011,Other,10,2,units\n',
      );

      final result = await service.importCsv(testFilePath: file.path);

      expect(result.added, 2);
      expect(result.skipped, 0);
      final products = await db.productsDao.getAll();
      expect(products.length, 2);
    });

    test('skips duplicate by barcode', () async {
      await _addProduct(db, catId: catId, name: 'Milk', barcode: '1234');

      final file = await writeCsv(
        'name,barcode,category,quantity,threshold,unit\n'
        'Milk,1234,Other,5,2,units\n', // same barcode
      );

      final result = await service.importCsv(testFilePath: file.path);

      expect(result.added, 0);
      expect(result.skipped, 1);
      final products = await db.productsDao.getAll();
      expect(products.length, 1); // still just the original
    });

    test('skips duplicate by name when no barcode', () async {
      await _addProduct(db, catId: catId, name: 'Salt');

      final file = await writeCsv(
        'name,barcode,category,quantity,threshold,unit\n'
        'Salt,,Other,5,2,units\n', // same name, no barcode
      );

      final result = await service.importCsv(testFilePath: file.path);

      expect(result.added, 0);
      expect(result.skipped, 1);
    });

    test('adds product with same name if barcodes differ', () async {
      await _addProduct(db, catId: catId, name: 'Water', barcode: '1111');

      final file = await writeCsv(
        'name,barcode,category,quantity,threshold,unit\n'
        'Water,2222,Other,5,2,units\n', // same name but different barcode
      );

      final result = await service.importCsv(testFilePath: file.path);

      expect(result.added, 1); // treated as different product (different barcode)
    });

    test('skips rows with missing fields', () async {
      final file = await writeCsv(
        'name,barcode,category,quantity,threshold,unit\n'
        'Incomplete\n', // only 1 column
      );

      final result = await service.importCsv(testFilePath: file.path);

      expect(result.added, 0);
      expect(result.skipped, 0);
    });

    test('empty CSV (header only) returns zero added', () async {
      final file = await writeCsv(
        'name,barcode,category,quantity,threshold,unit\n',
      );

      final result = await service.importCsv(testFilePath: file.path);

      expect(result.added, 0);
      expect(result.skipped, 0);
    });

    test('mixed: some new, some duplicate', () async {
      await _addProduct(db, catId: catId, name: 'Existing', barcode: '9999');

      final file = await writeCsv(
        'name,barcode,category,quantity,threshold,unit\n'
        'Existing,9999,Other,5,2,units\n'
        'New Product,8888,Other,3,1,units\n',
      );

      final result = await service.importCsv(testFilePath: file.path);

      expect(result.added, 1);
      expect(result.skipped, 1);
    });
  });
}
