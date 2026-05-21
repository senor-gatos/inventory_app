import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ── Manual shopping item ──────────────────────────────────────────────────────

class ManualShoppingItem {
  final String id;
  final String name;

  const ManualShoppingItem({required this.id, required this.name});

  Map<String, dynamic> toJson() => {'id': id, 'name': name};

  factory ManualShoppingItem.fromJson(Map<String, dynamic> j) =>
      ManualShoppingItem(id: j['id'] as String, name: j['name'] as String);
}

// ── Excluded products (by inventory product ID) ───────────────────────────────

class ExcludedProductsNotifier extends StateNotifier<Set<int>> {
  ExcludedProductsNotifier() : super({}) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('excluded_products') ?? [];
    state = raw.map(int.parse).toSet();
  }

  Future<void> exclude(int productId) async {
    state = {...state, productId};
    await _save();
  }

  Future<void> restore(int productId) async {
    state = state.difference({productId});
    await _save();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
        'excluded_products', state.map((i) => i.toString()).toList());
  }
}

final excludedProductsProvider =
    StateNotifierProvider<ExcludedProductsNotifier, Set<int>>(
  (ref) => ExcludedProductsNotifier(),
);

// ── Manual items ──────────────────────────────────────────────────────────────

class ManualShoppingNotifier extends StateNotifier<List<ManualShoppingItem>> {
  ManualShoppingNotifier() : super([]) {
    _load();
  }

  int _seq = 0;

  Future<void> add(String name) async {
    final id = '${DateTime.now().microsecondsSinceEpoch}_${_seq++}';
    state = [...state, ManualShoppingItem(id: id, name: name)];
    await _save();
  }

  Future<void> remove(String id) async {
    state = state.where((i) => i.id != id).toList();
    await _save();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('manual_shopping') ?? [];
    state = raw
        .map((s) => ManualShoppingItem.fromJson(
            jsonDecode(s) as Map<String, dynamic>))
        .toList();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
        'manual_shopping', state.map((i) => jsonEncode(i.toJson())).toList());
  }
}

final manualShoppingProvider =
    StateNotifierProvider<ManualShoppingNotifier, List<ManualShoppingItem>>(
  (ref) => ManualShoppingNotifier(),
);
