import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import 'tables/categories_table.dart';
import 'tables/products_table.dart';
import 'daos/categories_dao.dart';
import 'daos/products_dao.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Categories, Products], daos: [CategoriesDao, ProductsDao])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            // Drift stores DateTime as INTEGER (Unix ms). NULL = not set.
            await customStatement(
              'ALTER TABLE products ADD COLUMN expiration_date INTEGER',
            );
            await customStatement(
              'ALTER TABLE products ADD COLUMN purchased_at INTEGER',
            );
          }
        },
      );
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'inventory.db'));
    return NativeDatabase.createInBackground(file);
  });
}
