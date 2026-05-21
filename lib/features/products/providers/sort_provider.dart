import 'package:flutter_riverpod/flutter_riverpod.dart';

enum SortOption { lowStockFirst, nameAsc, nameDesc, qtyAsc, qtyDesc }
enum GroupBy { none, category }

final sortOptionProvider =
    StateProvider<SortOption>((ref) => SortOption.lowStockFirst);

final groupByProvider = StateProvider<GroupBy>((ref) => GroupBy.none);
