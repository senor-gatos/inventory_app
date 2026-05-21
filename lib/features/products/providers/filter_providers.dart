import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'filter_providers.g.dart';

@riverpod
class SelectedCategory extends _$SelectedCategory {
  @override
  int? build() => null; // null = All

  void select(int? categoryId) => state = categoryId;
}

@riverpod
class SearchQuery extends _$SearchQuery {
  @override
  String build() => '';

  void update(String query) => state = query;
}
