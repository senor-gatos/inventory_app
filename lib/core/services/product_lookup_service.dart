import 'dart:convert';
import 'package:http/http.dart' as http;

class ProductDraft {
  final String name;
  final String? suggestedCategory;

  const ProductDraft({required this.name, this.suggestedCategory});
}

class ProductLookupService {
  // Tried in order — first hit wins.
  static const _openFactsBases = [
    'https://world.openfoodfacts.org/api/v0/product',   // food & drink
    'https://world.openbeautyfacts.org/api/v0/product', // personal care / beauty
    'https://world.openproductsfacts.org/api/v0/product', // cleaning & general
  ];

  static const _upcItemDbUrl =
      'https://api.upcitemdb.com/prod/trial/lookup'; // 100 req/day, no key

  static const _categoryKeywords = {
    // Food & Drink
    'food': 'Food & Drink',
    'beverage': 'Food & Drink',
    'drink': 'Food & Drink',
    'snack': 'Food & Drink',
    'dairy': 'Food & Drink',
    'meat': 'Food & Drink',
    'bread': 'Food & Drink',
    'cereal': 'Food & Drink',
    'grocery': 'Food & Drink',
    'fruit': 'Food & Drink',
    'vegetable': 'Food & Drink',
    'sauce': 'Food & Drink',
    'spice': 'Food & Drink',
    // Cleaning & Household
    'cleaning': 'Cleaning & Household',
    'household': 'Cleaning & Household',
    'detergent': 'Cleaning & Household',
    'laundry': 'Cleaning & Household',
    'paper': 'Cleaning & Household',
    'trash': 'Cleaning & Household',
    'garbage': 'Cleaning & Household',
    // Personal Care
    'hygiene': 'Personal Care',
    'beauty': 'Personal Care',
    'personal care': 'Personal Care',
    'personal': 'Personal Care',
    'health': 'Personal Care',
    'cosmetic': 'Personal Care',
    'hair': 'Personal Care',
    'skin': 'Personal Care',
    'dental': 'Personal Care',
    'shampoo': 'Personal Care',
    'soap': 'Personal Care',
    'deodorant': 'Personal Care',
    // Electronics
    'electronic': 'Electronics',
    'computer': 'Electronics',
    'laptop': 'Electronics',
    'phone': 'Electronics',
    'tablet': 'Electronics',
    'camera': 'Electronics',
    'cable': 'Electronics',
    'charger': 'Electronics',
    'headphone': 'Electronics',
    'speaker': 'Electronics',
    // Office
    'office': 'Office',
    'stationery': 'Office',
    'printer': 'Office',
    'pen': 'Office',
    'notebook': 'Office',
  };

  /// Looks up a product by barcode, trying multiple free APIs in order.
  /// Pass [client] to inject a mock HTTP client in tests.
  static Future<ProductDraft?> lookup(
    String barcode, {
    http.Client? client,
  }) async {
    final httpClient = client ?? http.Client();
    try {
      // 1. Try all three Open*Facts databases
      for (final base in _openFactsBases) {
        final draft = await _lookupOpenFacts(barcode, base, httpClient);
        if (draft != null) return draft;
      }
      // 2. Fall back to UPC Item DB (broader product range)
      return await _lookupUpcItemDb(barcode, httpClient);
    } finally {
      if (client == null) httpClient.close();
    }
  }

  static Future<ProductDraft?> _lookupOpenFacts(
      String barcode, String base, http.Client client) async {
    try {
      final response = await client
          .get(Uri.parse('$base/$barcode.json'))
          .timeout(const Duration(seconds: 5));
      if (response.statusCode != 200) return null;

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      if (json['status'] != 1) return null;

      final product = json['product'] as Map<String, dynamic>;
      final rawName = (product['product_name'] as String?)?.trim() ?? '';
      final name = rawName.isNotEmpty
          ? rawName
          : ((product['brands'] as String?)?.trim() ?? '');
      if (name.isEmpty) return null;

      final tags =
          (product['categories_tags'] as List<dynamic>?)?.cast<String>() ?? [];
      return ProductDraft(name: name, suggestedCategory: mapCategory(tags));
    } catch (_) {
      return null;
    }
  }

  static Future<ProductDraft?> _lookupUpcItemDb(
      String barcode, http.Client client) async {
    try {
      final response = await client
          .get(Uri.parse('$_upcItemDbUrl?upc=$barcode'))
          .timeout(const Duration(seconds: 5));
      if (response.statusCode != 200) return null;

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      if (json['code'] != 'OK') return null;

      final items = json['items'] as List<dynamic>?;
      if (items == null || items.isEmpty) return null;

      final item = items.first as Map<String, dynamic>;
      final name = (item['title'] as String?)?.trim() ?? '';
      if (name.isEmpty) return null;

      // UPC Item DB returns a category path like "Electronics > Computers > Laptops"
      final category = (item['category'] as String?) ?? '';
      return ProductDraft(
          name: name, suggestedCategory: mapCategory([category]));
    } catch (_) {
      return null;
    }
  }

  /// Maps a list of category strings to our predefined category name.
  /// Works for both Open*Facts tags (e.g. 'en:dairy-products') and
  /// UPC Item DB paths (e.g. 'Electronics > Computers').
  static String? mapCategory(List<String> tags) {
    for (final tag in tags) {
      final lower = tag.toLowerCase();
      for (final entry in _categoryKeywords.entries) {
        if (lower.contains(entry.key)) return entry.value;
      }
    }
    return null;
  }
}
