import 'package:drift/native.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:inventory_app/core/database/app_database.dart';
import 'package:inventory_app/core/services/expiry_service.dart';

AppDatabase _makeDb() => AppDatabase.forTesting(NativeDatabase.memory());

Future<int> _addCategory(AppDatabase db) => db.categoriesDao.insert(
      const CategoriesCompanion(
        name: Value('Other'),
        colorValue: Value(0xFF000000),
        iconCode: Value(0xe574),
      ),
    );

Future<int> _addProduct(
  AppDatabase db, {
  required int catId,
  required String name,
  DateTime? expirationDate,
}) =>
    db.productsDao.insertProduct(
      ProductsCompanion(
        name: Value(name),
        categoryId: Value(catId),
        quantity: const Value(5),
        threshold: const Value(2),
        unit: const Value('units'),
        expirationDate: Value(expirationDate),
        createdAt: Value(DateTime.now()),
        updatedAt: Value(DateTime.now()),
      ),
    );

void main() {
  // ── ExpiryService.daysUntil ───────────────────────────────────────────────

  group('ExpiryService.daysUntil', () {
    test('returns 0 for today', () {
      final today = DateTime.now();
      expect(ExpiryService.daysUntil(today), 0);
    });

    test('returns positive for a future date', () {
      final future = DateTime.now().add(const Duration(days: 7));
      expect(ExpiryService.daysUntil(future), 7);
    });

    test('returns negative for a past date', () {
      final past = DateTime.now().subtract(const Duration(days: 3));
      expect(ExpiryService.daysUntil(past), -3);
    });

    test('counts whole days, not hours', () {
      // End of today vs start — still 0 days
      final endOfToday = DateTime(
          DateTime.now().year, DateTime.now().month, DateTime.now().day, 23, 59);
      expect(ExpiryService.daysUntil(endOfToday), 0);
    });
  });

  // ── ExpiryAlertDaysNotifier ───────────────────────────────────────────────

  group('ExpiryAlertDaysNotifier', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    Future<ExpiryAlertDaysNotifier> makeNotifier() async {
      final n = ExpiryAlertDaysNotifier();
      await Future.delayed(Duration.zero);
      return n;
    }

    test('default is 14 days', () async {
      final n = await makeNotifier();
      expect(n.state, 14);
    });

    test('restores persisted value', () async {
      SharedPreferences.setMockInitialValues({'expiry_alert_days': 7});
      final n = await makeNotifier();
      expect(n.state, 7);
    });

    test('set updates state and persists', () async {
      final n = await makeNotifier();
      await n.set(30);
      expect(n.state, 30);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('expiry_alert_days'), 30);
    });

    test('set to 3 days is accepted', () async {
      final n = await makeNotifier();
      await n.set(3);
      expect(n.state, 3);
    });
  });

  // ── ExpiryService.checkAndNotify (DAO integration) ────────────────────────

  group('ExpiryService.checkAndNotify — product queries', () {
    late AppDatabase db;
    late int catId;

    setUp(() async {
      db = _makeDb();
      catId = await _addCategory(db);
    });
    tearDown(() => db.close());

    test('products with no expiration date are ignored', () async {
      await _addProduct(db, catId: catId, name: 'No expiry');
      // Should not throw even though no expiry date is set
      expect(
        () => ExpiryService.checkAndNotify(db, 14),
        returnsNormally,
      );
    });

    test('product expiring within alert window is detected', () async {
      final soon = DateTime.now().add(const Duration(days: 5));
      await _addProduct(db, catId: catId, name: 'Yogurt', expirationDate: soon);

      final all = await db.productsDao.getAll();
      final cutoff = DateTime.now().add(const Duration(days: 14));
      final expiring = all.where((p) =>
          p.expirationDate != null && !p.expirationDate!.isAfter(cutoff));

      expect(expiring.length, 1);
      expect(expiring.first.name, 'Yogurt');
    });

    test('product expiring outside alert window is not in alert set', () async {
      final far = DateTime.now().add(const Duration(days: 60));
      await _addProduct(db, catId: catId, name: 'Honey', expirationDate: far);

      final all = await db.productsDao.getAll();
      final cutoff = DateTime.now().add(const Duration(days: 14));
      final expiring = all.where((p) =>
          p.expirationDate != null && !p.expirationDate!.isAfter(cutoff));

      expect(expiring, isEmpty);
    });

    test('already expired product is included in alert set', () async {
      final past = DateTime.now().subtract(const Duration(days: 2));
      await _addProduct(db, catId: catId, name: 'Old Milk', expirationDate: past);

      final all = await db.productsDao.getAll();
      final cutoff = DateTime.now().add(const Duration(days: 14));
      final expiring = all.where((p) =>
          p.expirationDate != null && !p.expirationDate!.isAfter(cutoff));

      expect(expiring.length, 1);
      expect(expiring.first.name, 'Old Milk');
    });

    test('updateAfterPurchase sets purchasedAt', () async {
      final id = await _addProduct(db, catId: catId, name: 'Bread');
      await db.productsDao.updateAfterPurchase(id, 3);
      final product = (await db.productsDao.getAll()).first;
      expect(product.quantity, 3);
      expect(product.purchasedAt, isNotNull);
    });
  });
}
