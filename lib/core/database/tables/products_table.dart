import 'package:drift/drift.dart';
import 'categories_table.dart';

class Products extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 128)();
  TextColumn get barcode => text().nullable()();
  IntColumn get categoryId => integer().references(Categories, #id)();
  IntColumn get quantity => integer().withDefault(const Constant(0))();
  IntColumn get threshold => integer().withDefault(const Constant(5))();
  TextColumn get unit => text().withDefault(const Constant('units'))();
  DateTimeColumn get expirationDate => dateTime().nullable()();
  DateTimeColumn get purchasedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}
