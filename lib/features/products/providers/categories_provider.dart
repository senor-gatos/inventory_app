import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';

part 'categories_provider.g.dart';

@riverpod
Stream<List<Category>> categories(Ref ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.categoriesDao.watchAll();
}
