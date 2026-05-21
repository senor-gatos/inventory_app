import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_app/core/database/app_database.dart';
import 'package:inventory_app/features/products/providers/sort_provider.dart';

Product makeProduct({
  required int id,
  required String name,
  required int quantity,
  int threshold = 2,
  int categoryId = 1,
}) =>
    Product(
      id: id,
      name: name,
      barcode: null,
      categoryId: categoryId,
      quantity: quantity,
      threshold: threshold,
      unit: 'units',
      createdAt: DateTime(2025),
      updatedAt: DateTime(2025),
    );

void main() {
  // ── applySort ──────────────────────────────────────────────────────────────

  group('applySort — lowStockFirst', () {
    test('low-stock items come before well-stocked items', () {
      final list = [
        makeProduct(id: 1, name: 'Bread',  quantity: 10, threshold: 2),
        makeProduct(id: 2, name: 'Milk',   quantity: 1,  threshold: 5),
        makeProduct(id: 3, name: 'Butter', quantity: 8,  threshold: 2),
      ];
      applySort(list, SortOption.lowStockFirst);
      expect(list.first.name, 'Milk'); // only low-stock item
    });

    test('within same stock tier, sorts alphabetically', () {
      final list = [
        makeProduct(id: 1, name: 'Zebra',  quantity: 1, threshold: 5),
        makeProduct(id: 2, name: 'Apple',  quantity: 0, threshold: 5),
        makeProduct(id: 3, name: 'Mango',  quantity: 2, threshold: 5),
      ];
      applySort(list, SortOption.lowStockFirst);
      expect(list.map((p) => p.name).toList(), ['Apple', 'Mango', 'Zebra']);
    });

    test('product exactly at threshold counts as low stock', () {
      final list = [
        makeProduct(id: 1, name: 'OK',    quantity: 3, threshold: 2),
        makeProduct(id: 2, name: 'AtMin', quantity: 2, threshold: 2),
      ];
      applySort(list, SortOption.lowStockFirst);
      expect(list.first.name, 'AtMin');
    });
  });

  group('applySort — nameAsc', () {
    test('sorts alphabetically A to Z', () {
      final list = [
        makeProduct(id: 1, name: 'Zebra', quantity: 5),
        makeProduct(id: 2, name: 'Apple', quantity: 5),
        makeProduct(id: 3, name: 'Mango', quantity: 5),
      ];
      applySort(list, SortOption.nameAsc);
      expect(list.map((p) => p.name).toList(), ['Apple', 'Mango', 'Zebra']);
    });
  });

  group('applySort — nameDesc', () {
    test('sorts alphabetically Z to A', () {
      final list = [
        makeProduct(id: 1, name: 'Apple', quantity: 5),
        makeProduct(id: 2, name: 'Zebra', quantity: 5),
        makeProduct(id: 3, name: 'Mango', quantity: 5),
      ];
      applySort(list, SortOption.nameDesc);
      expect(list.map((p) => p.name).toList(), ['Zebra', 'Mango', 'Apple']);
    });
  });

  group('applySort — qtyAsc', () {
    test('sorts quantity low to high', () {
      final list = [
        makeProduct(id: 1, name: 'A', quantity: 10),
        makeProduct(id: 2, name: 'B', quantity: 2),
        makeProduct(id: 3, name: 'C', quantity: 7),
      ];
      applySort(list, SortOption.qtyAsc);
      expect(list.map((p) => p.quantity).toList(), [2, 7, 10]);
    });
  });

  group('applySort — qtyDesc', () {
    test('sorts quantity high to low', () {
      final list = [
        makeProduct(id: 1, name: 'A', quantity: 2),
        makeProduct(id: 2, name: 'B', quantity: 10),
        makeProduct(id: 3, name: 'C', quantity: 7),
      ];
      applySort(list, SortOption.qtyDesc);
      expect(list.map((p) => p.quantity).toList(), [10, 7, 2]);
    });
  });

  group('applySort — edge cases', () {
    test('empty list does not throw', () {
      expect(() => applySort([], SortOption.nameAsc), returnsNormally);
    });

    test('single item list is unchanged', () {
      final list = [makeProduct(id: 1, name: 'Solo', quantity: 5)];
      applySort(list, SortOption.qtyDesc);
      expect(list.first.name, 'Solo');
    });
  });

  // ── groupByCategory ────────────────────────────────────────────────────────

  group('groupByCategory', () {
    final catMap = {1: 'Food & Drink', 2: 'Cleaning & Household'};

    test('products are grouped under correct category names', () {
      final products = [
        makeProduct(id: 1, name: 'Milk',   quantity: 5, categoryId: 1),
        makeProduct(id: 2, name: 'Bleach', quantity: 3, categoryId: 2),
        makeProduct(id: 3, name: 'Bread',  quantity: 2, categoryId: 1),
      ];
      final sections = groupByCategory(products, catMap);

      expect(sections.keys, containsAll(['Food & Drink', 'Cleaning & Household']));
      expect(sections['Food & Drink']!.map((p) => p.name),
          containsAll(['Milk', 'Bread']));
      expect(sections['Cleaning & Household']!.first.name, 'Bleach');
    });

    test('preserves insertion order within each group', () {
      final products = [
        makeProduct(id: 1, name: 'Zebra', quantity: 5, categoryId: 1),
        makeProduct(id: 2, name: 'Apple', quantity: 5, categoryId: 1),
        makeProduct(id: 3, name: 'Mango', quantity: 5, categoryId: 1),
      ];
      final sections = groupByCategory(products, catMap);
      expect(sections['Food & Drink']!.map((p) => p.name).toList(),
          ['Zebra', 'Apple', 'Mango']);
    });

    test('unknown category falls back to "Other"', () {
      final products = [
        makeProduct(id: 1, name: 'Mystery', quantity: 1, categoryId: 99),
      ];
      final sections = groupByCategory(products, catMap);
      expect(sections.containsKey('Other'), isTrue);
    });

    test('empty list returns empty map', () {
      expect(groupByCategory([], catMap), isEmpty);
    });

    test('single category produces one section', () {
      final products = [
        makeProduct(id: 1, name: 'Milk',  quantity: 5, categoryId: 1),
        makeProduct(id: 2, name: 'Bread', quantity: 3, categoryId: 1),
      ];
      final sections = groupByCategory(products, catMap);
      expect(sections.length, 1);
      expect(sections['Food & Drink']!.length, 2);
    });
  });
}
