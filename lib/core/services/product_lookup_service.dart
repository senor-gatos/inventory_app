import 'dart:convert';
import 'package:http/http.dart' as http;

class ProductDraft {
  final String name;
  final String? suggestedCategory;

  const ProductDraft({required this.name, this.suggestedCategory});
}

class ProductLookupService {
  static const _baseUrl = 'https://world.openfoodfacts.org/api/v0/product';

  static const _categoryKeywords = {
    'food': 'Food & Drink',
    'beverage': 'Food & Drink',
    'drink': 'Food & Drink',
    'snack': 'Food & Drink',
    'dairy': 'Food & Drink',
    'meat': 'Food & Drink',
    'bread': 'Food & Drink',
    'cereal': 'Food & Drink',
    'cleaning': 'Cleaning & Household',
    'household': 'Cleaning & Household',
    'detergent': 'Cleaning & Household',
    'paper': 'Cleaning & Household',
    'hygiene': 'Personal Care',
    'beauty': 'Personal Care',
    'personal': 'Personal Care',
    'health': 'Personal Care',
    'cosmetic': 'Personal Care',
    'electronic': 'Electronics',
    'office': 'Office',
  };

  /// Looks up a product by barcode via Open Food Facts.
  /// Pass [client] to inject a mock HTTP client in tests.
  static Future<ProductDraft?> lookup(
    String barcode, {
    http.Client? client,
  }) async {
    final httpClient = client ?? http.Client();
    try {
      final uri = Uri.parse('$_baseUrl/$barcode.json');
      final response =
          await httpClient.get(uri).timeout(const Duration(seconds: 5));
      if (response.statusCode != 200) return null;

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      if (json['status'] != 1) return null;

      final product = json['product'] as Map<String, dynamic>;
      final rawName = (product['product_name'] as String?)?.trim() ?? '';
      final name = rawName.isNotEmpty
          ? rawName
          : ((product['brands'] as String?)?.trim() ?? '');
      if (name.isEmpty) return null;

      final categoriesRaw =
          (product['categories_tags'] as List<dynamic>?)?.cast<String>() ?? [];
      String? suggestedCategory;
      for (final tag in categoriesRaw) {
        final lower = tag.toLowerCase();
        for (final entry in _categoryKeywords.entries) {
          if (lower.contains(entry.key)) {
            suggestedCategory = entry.value;
            break;
          }
        }
        if (suggestedCategory != null) break;
      }

      return ProductDraft(name: name, suggestedCategory: suggestedCategory);
    } catch (_) {
      return null;
    } finally {
      if (client == null) httpClient.close();
    }
  }

  /// Exposed for testing: maps a list of Open Food Facts category tags to
  /// our predefined category name, or null if no keyword matches.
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
