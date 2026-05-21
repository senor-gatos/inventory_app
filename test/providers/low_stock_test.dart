import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_app/core/database/app_database.dart';

// The low-stock rule is: quantity <= threshold.
// Test the logic directly without needing Riverpod or a database.
List<Product> filterLowStock(List<Product> products) =>
    products.where((p) => p.quantity <= p.threshold).toList();

Product makeProduct({
  required int id,
  required String name,
  required int quantity,
  required int threshold,
}) =>
    Product(
      id: id,
      name: name,
      barcode: null,
      categoryId: 1,
      quantity: quantity,
      threshold: threshold,
      unit: 'units',
      createdAt: DateTime(2025),
      updatedAt: DateTime(2025),
    );

void main() {
  group('Low-stock filtering', () {
    test('returns empty list when all products are above threshold', () {
      final products = [
        makeProduct(id: 1, name: 'Milk', quantity: 5, threshold: 2),
        makeProduct(id: 2, name: 'Bread', quantity: 10, threshold: 3),
      ];
      expect(filterLowStock(products), isEmpty);
    });

    test('returns product exactly at threshold', () {
      final products = [
        makeProduct(id: 1, name: 'Eggs', quantity: 2, threshold: 2),
      ];
      final result = filterLowStock(products);
      expect(result.length, 1);
      expect(result.first.name, 'Eggs');
    });

    test('returns product below threshold', () {
      final products = [
        makeProduct(id: 1, name: 'Coffee', quantity: 1, threshold: 5),
      ];
      final result = filterLowStock(products);
      expect(result.length, 1);
    });

    test('excludes product one above threshold', () {
      final products = [
        makeProduct(id: 1, name: 'Sugar', quantity: 3, threshold: 2),
      ];
      expect(filterLowStock(products), isEmpty);
    });

    test('returns only low-stock items from a mixed list', () {
      final products = [
        makeProduct(id: 1, name: 'OK Item',   quantity: 10, threshold: 3),
        makeProduct(id: 2, name: 'Low Item',  quantity: 1,  threshold: 5),
        makeProduct(id: 3, name: 'At Limit',  quantity: 2,  threshold: 2),
        makeProduct(id: 4, name: 'Also OK',   quantity: 6,  threshold: 5),
      ];
      final result = filterLowStock(products);
      expect(result.length, 2);
      expect(result.map((p) => p.name), containsAll(['Low Item', 'At Limit']));
    });

    test('returns empty list for empty input', () {
      expect(filterLowStock([]), isEmpty);
    });

    test('quantity 0 is always low-stock (threshold >= 0)', () {
      final products = [
        makeProduct(id: 1, name: 'Empty', quantity: 0, threshold: 0),
      ];
      expect(filterLowStock(products).length, 1);
    });
  });
}
