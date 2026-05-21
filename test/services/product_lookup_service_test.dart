import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:inventory_app/core/services/product_lookup_service.dart';

http.Client _mockClient(Map<String, dynamic> body, {int statusCode = 200}) {
  return MockClient((_) async => http.Response(jsonEncode(body), statusCode));
}

void main() {
  group('ProductLookupService.lookup', () {
    test('returns ProductDraft with name when product is found', () async {
      final client = _mockClient({
        'status': 1,
        'product': {
          'product_name': 'Whole Milk',
          'brands': 'FarmCo',
          'categories_tags': ['en:dairies', 'en:milks'],
        },
      });

      final draft = await ProductLookupService.lookup('1234567890', client: client);

      expect(draft, isNotNull);
      expect(draft!.name, 'Whole Milk');
    });

    test('falls back to brand when product_name is absent', () async {
      final client = _mockClient({
        'status': 1,
        'product': {
          'product_name': '',
          'brands': 'BrandOnly',
          'categories_tags': <String>[],
        },
      });

      final draft = await ProductLookupService.lookup('0000000001', client: client);

      expect(draft, isNotNull);
      expect(draft!.name, 'BrandOnly');
    });

    test('returns null when API status is 0 (not found)', () async {
      final client = _mockClient({'status': 0, 'product': {}});

      final draft = await ProductLookupService.lookup('0000000000', client: client);

      expect(draft, isNull);
    });

    test('returns null on non-200 HTTP status', () async {
      final client = _mockClient({}, statusCode: 404);

      final draft = await ProductLookupService.lookup('bad', client: client);

      expect(draft, isNull);
    });

    test('returns null when both name and brand are empty', () async {
      final client = _mockClient({
        'status': 1,
        'product': {'product_name': '', 'brands': '', 'categories_tags': []},
      });

      final draft = await ProductLookupService.lookup('1111111111', client: client);

      expect(draft, isNull);
    });

    test('returns null on network exception', () async {
      final client = MockClient((_) async => throw Exception('No network'));

      final draft = await ProductLookupService.lookup('2222222222', client: client);

      expect(draft, isNull);
    });
  });

  group('ProductLookupService.mapCategory', () {
    test('maps dairy tag to Food & Drink', () {
      // 'en:dairy-products' contains the keyword 'dairy'
      expect(
        ProductLookupService.mapCategory(['en:dairy-products']),
        'Food & Drink',
      );
    });

    test('maps cleaning tag to Cleaning & Household', () {
      expect(
        ProductLookupService.mapCategory(['en:cleaning-products']),
        'Cleaning & Household',
      );
    });

    test('maps hygiene tag to Personal Care', () {
      expect(
        ProductLookupService.mapCategory(['en:hygiene']),
        'Personal Care',
      );
    });

    test('maps electronic tag to Electronics', () {
      expect(
        ProductLookupService.mapCategory(['en:electronic-devices']),
        'Electronics',
      );
    });

    test('maps office tag to Office', () {
      expect(
        ProductLookupService.mapCategory(['en:office-supplies']),
        'Office',
      );
    });

    test('returns null for unrecognised tags', () {
      expect(
        ProductLookupService.mapCategory(['en:unknown-stuff']),
        isNull,
      );
    });

    test('returns null for empty tag list', () {
      expect(ProductLookupService.mapCategory([]), isNull);
    });

    test('matches first tag that contains a keyword', () {
      // 'beverage' matches Food & Drink before 'cleaning' would match Cleaning
      expect(
        ProductLookupService.mapCategory(['en:beverages', 'en:cleaning']),
        'Food & Drink',
      );
    });
  });
}
