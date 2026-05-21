import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';

enum SortOption { lowStockFirst, nameAsc, nameDesc, qtyAsc, qtyDesc }
enum GroupBy { none, category }

final sortOptionProvider =
    StateProvider<SortOption>((ref) => SortOption.lowStockFirst);

final groupByProvider = StateProvider<GroupBy>((ref) => GroupBy.none);

/// Sorts [list] in-place according to [sort].
void applySort(List<Product> list, SortOption sort) {
  list.sort((a, b) {
    switch (sort) {
      case SortOption.lowStockFirst:
        final aLow = a.quantity <= a.threshold ? 0 : 1;
        final bLow = b.quantity <= b.threshold ? 0 : 1;
        if (aLow != bLow) return aLow - bLow;
        return a.name.compareTo(b.name);
      case SortOption.nameAsc:
        return a.name.compareTo(b.name);
      case SortOption.nameDesc:
        return b.name.compareTo(a.name);
      case SortOption.qtyAsc:
        return a.quantity.compareTo(b.quantity);
      case SortOption.qtyDesc:
        return b.quantity.compareTo(a.quantity);
    }
  });
}

/// Groups [products] by category name, preserving the existing order within
/// each group. Returns an ordered map of categoryName → products.
Map<String, List<Product>> groupByCategory(
  List<Product> products,
  Map<int, String> catMap,
) {
  final sections = <String, List<Product>>{};
  for (final p in products) {
    final cat = catMap[p.categoryId] ?? 'Other';
    (sections[cat] ??= []).add(p);
  }
  return sections;
}
