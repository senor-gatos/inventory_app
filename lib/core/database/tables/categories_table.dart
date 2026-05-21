import 'package:drift/drift.dart';

class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 64)();
  IntColumn get colorValue => integer()();
  IntColumn get iconCode => integer()();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
}
