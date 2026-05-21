import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:inventory_app/features/shopping_list/providers/shopping_list_providers.dart';

// Allow async constructor load to complete
Future<T> make<T>(T notifier) async {
  await Future.delayed(Duration.zero);
  return notifier;
}

void main() {
  // ── ManualShoppingItem serialization ───────────────────────────────────────

  group('ManualShoppingItem', () {
    test('toJson / fromJson round-trips correctly', () {
      const item = ManualShoppingItem(id: 'abc123', name: 'Bread');
      final json = item.toJson();
      final restored = ManualShoppingItem.fromJson(json);
      expect(restored.id, item.id);
      expect(restored.name, item.name);
    });

    test('toJson produces expected keys', () {
      const item = ManualShoppingItem(id: '1', name: 'Milk');
      final json = item.toJson();
      expect(json.containsKey('id'), isTrue);
      expect(json.containsKey('name'), isTrue);
      expect(json['id'], '1');
      expect(json['name'], 'Milk');
    });
  });

  // ── ExcludedProductsNotifier ───────────────────────────────────────────────

  group('ExcludedProductsNotifier', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('initial state is empty', () async {
      final n = await make(ExcludedProductsNotifier());
      expect(n.state, isEmpty);
    });

    test('exclude adds product ID to state', () async {
      final n = await make(ExcludedProductsNotifier());
      await n.exclude(42);
      expect(n.state, contains(42));
    });

    test('excluding multiple IDs accumulates them', () async {
      final n = await make(ExcludedProductsNotifier());
      await n.exclude(1);
      await n.exclude(2);
      await n.exclude(3);
      expect(n.state, containsAll([1, 2, 3]));
    });

    test('excluding the same ID twice does not duplicate', () async {
      final n = await make(ExcludedProductsNotifier());
      await n.exclude(7);
      await n.exclude(7);
      expect(n.state.where((id) => id == 7).length, 1);
    });

    test('restore removes product ID from state', () async {
      final n = await make(ExcludedProductsNotifier());
      await n.exclude(10);
      await n.exclude(20);
      await n.restore(10);
      expect(n.state, isNot(contains(10)));
      expect(n.state, contains(20));
    });

    test('restoring a non-excluded ID is a no-op', () async {
      final n = await make(ExcludedProductsNotifier());
      await n.exclude(5);
      await n.restore(99); // was never excluded
      expect(n.state, contains(5));
      expect(n.state.length, 1);
    });

    test('persists excluded IDs to SharedPreferences', () async {
      final n = await make(ExcludedProductsNotifier());
      await n.exclude(11);
      await n.exclude(22);
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getStringList('excluded_products') ?? [];
      expect(stored, containsAll(['11', '22']));
    });

    test('restores persisted IDs on next load', () async {
      SharedPreferences.setMockInitialValues({
        'excluded_products': ['3', '6', '9'],
      });
      final n = await make(ExcludedProductsNotifier());
      expect(n.state, containsAll([3, 6, 9]));
    });

    test('persist after restore removes the ID from storage', () async {
      final n = await make(ExcludedProductsNotifier());
      await n.exclude(50);
      await n.restore(50);
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getStringList('excluded_products') ?? [];
      expect(stored, isNot(contains('50')));
    });
  });

  // ── ManualShoppingNotifier ─────────────────────────────────────────────────

  group('ManualShoppingNotifier', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('initial state is empty', () async {
      final n = await make(ManualShoppingNotifier());
      expect(n.state, isEmpty);
    });

    test('add creates a new item with the given name', () async {
      final n = await make(ManualShoppingNotifier());
      await n.add('Coffee');
      expect(n.state.length, 1);
      expect(n.state.first.name, 'Coffee');
    });

    test('add assigns a unique non-empty id', () async {
      final n = await make(ManualShoppingNotifier());
      await n.add('Item A');
      await n.add('Item B');
      final ids = n.state.map((i) => i.id).toList();
      expect(ids.first, isNotEmpty);
      expect(ids.toSet().length, 2); // both IDs are distinct
    });

    test('add multiple items accumulates them in order', () async {
      final n = await make(ManualShoppingNotifier());
      await n.add('Bread');
      await n.add('Butter');
      await n.add('Eggs');
      expect(n.state.map((i) => i.name).toList(), ['Bread', 'Butter', 'Eggs']);
    });

    test('remove deletes item by id', () async {
      final n = await make(ManualShoppingNotifier());
      await n.add('Milk');
      final id = n.state.first.id;
      await n.remove(id);
      expect(n.state, isEmpty);
    });

    test('remove only deletes the targeted item', () async {
      final n = await make(ManualShoppingNotifier());
      await n.add('Apples');
      await n.add('Oranges');
      final id = n.state.first.id;
      await n.remove(id);
      expect(n.state.length, 1);
      expect(n.state.first.name, 'Oranges');
    });

    test('removing a non-existent id is a no-op', () async {
      final n = await make(ManualShoppingNotifier());
      await n.add('Sugar');
      await n.remove('does-not-exist');
      expect(n.state.length, 1);
    });

    test('persists items to SharedPreferences', () async {
      final n = await make(ManualShoppingNotifier());
      await n.add('Tea');
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getStringList('manual_shopping') ?? [];
      expect(stored.length, 1);
      expect(stored.first, contains('Tea'));
    });

    test('restores persisted items on next load', () async {
      // Pre-populate storage the way the notifier would write it
      final seed = ManualShoppingNotifier();
      await Future.delayed(Duration.zero);
      await seed.add('Pre-existing item');

      // New notifier instance reads from prefs
      final n = await make(ManualShoppingNotifier());
      expect(n.state.length, 1);
      expect(n.state.first.name, 'Pre-existing item');
    });

    test('persist after remove clears item from storage', () async {
      final n = await make(ManualShoppingNotifier());
      await n.add('Yoghurt');
      await n.remove(n.state.first.id);
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getStringList('manual_shopping') ?? [];
      expect(stored, isEmpty);
    });
  });
}
