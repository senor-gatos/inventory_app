import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/database/app_database.dart';
import 'core/database/database_provider.dart';
import 'core/notifications/notification_service.dart';
import 'core/router/app_router.dart';
import 'core/services/expiry_service.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.init();

  final container = ProviderContainer();
  final db = container.read(appDatabaseProvider);
  await _seedDefaultCategories(db);

  final alertDays = container.read(expiryAlertDaysProvider);
  await ExpiryService.checkAndNotify(db, alertDays);

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const InventoryApp(),
    ),
  );
}

// (name, ARGB color, material icon codePoint)
const _defaultCategories = [
  ('Food & Drink',         0xFF2E7D32, 0xe25c),  // Icons.fastfood
  ('Cleaning & Household', 0xFF1565C0, 0xe3b8),  // Icons.cleaning_services
  ('Personal Care',        0xFFAD1457, 0xe87e),  // Icons.face
  ('Electronics',          0xFF4527A0, 0xe1b1),  // Icons.devices
  ('Office',               0xFF00838F, 0xe8f9),  // Icons.work
  ('Other',                0xFF6D4C41, 0xe574),  // Icons.category
];

Future<void> _seedDefaultCategories(AppDatabase db) async {
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool('categories_seeded') == true) return;

  for (final (name, color, icon) in _defaultCategories) {
    await db.categoriesDao.insert(
      CategoriesCompanion(
        name: Value(name),
        colorValue: Value(color),
        iconCode: Value(icon),
        isDefault: const Value(true),
      ),
    );
  }
  await prefs.setBool('categories_seeded', true);
}

class InventoryApp extends ConsumerWidget {
  const InventoryApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp.router(
      title: 'Inventory',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: appRouter,
      debugShowCheckedModeBanner: false,
    );
  }
}
