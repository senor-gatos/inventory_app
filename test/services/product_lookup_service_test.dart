import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:inventory_app/core/services/product_lookup_service.dart';

// Returns the same body for every request URL
http.Client _alwaysReturn(Map<String, dynamic> body, {int statusCode = 200}) =>
    MockClient((_) async => http.Response(jsonEncode(body), statusCode));

// Returns a different response based on which host is called
http.Client _routedClient(Map<String, Map<String, dynamic>> hostResponses,
    {int defaultStatus = 404}) =>
    MockClient((request) async {
      final body = hostResponses[request.url.host];
      if (body == null) return http.Response('{}', defaultStatus);
      return http.Response(jsonEncode(body), 200);
    });

Map<String, dynamic> _openFactsHit(String name, List<String> tags) => {
      'status': 1,
      'product': {
        'product_name': name,
        'brands': '',
        'categories_tags': tags,
      },
    };

Map<String, dynamic> _openFactsMiss() => {'status': 0, 'product': {}};

Map<String, dynamic> _upcHit(String title, String category) => {
      'code': 'OK',
      'total': 1,
      'items': [
        {'title': title, 'category': category, 'brand': ''},
      ],
    };

Map<String, dynamic> _upcMiss() => {'code': 'INVALID_UPC', 'total': 0, 'items': []};

void main() {
  // ── Open Food Facts (primary) ─────────────────────────────────────────────

  group('ProductLookupService.lookup — Open Food Facts', () {
    test('returns ProductDraft with name when found', () async {
      final draft = await ProductLookupService.lookup(
        '1234567890',
        client: _alwaysReturn(_openFactsHit('Whole Milk', ['en:dairy-products'])),
      );
      expect(draft?.name, 'Whole Milk');
    });

    test('falls back to brand when product_name is empty', () async {
      final draft = await ProductLookupService.lookup(
        '0000000001',
        client: _alwaysReturn({
          'status': 1,
          'product': {'product_name': '', 'brands': 'BrandOnly', 'categories_tags': []},
        }),
      );
      expect(draft?.name, 'BrandOnly');
    });

    test('returns null when status is 0', () async {
      final draft = await ProductLookupService.lookup(
        '0000000000',
        client: _alwaysReturn(_openFactsMiss()),
      );
      expect(draft, isNull);
    });

    test('returns null when both name and brand are empty', () async {
      final draft = await ProductLookupService.lookup(
        '1111111111',
        client: _alwaysReturn({
          'status': 1,
          'product': {'product_name': '', 'brands': '', 'categories_tags': []},
        }),
      );
      expect(draft, isNull);
    });

    test('returns null on non-200 HTTP status', () async {
      final draft = await ProductLookupService.lookup(
        'bad',
        client: _alwaysReturn({}, statusCode: 404),
      );
      expect(draft, isNull);
    });

    test('returns null on network exception', () async {
      final draft = await ProductLookupService.lookup(
        '2222222222',
        client: MockClient((_) async => throw Exception('No network')),
      );
      expect(draft, isNull);
    });
  });

  // ── API fallback chain ────────────────────────────────────────────────────

  group('ProductLookupService.lookup — fallback chain', () {
    test('returns Open Beauty Facts result when Food Facts misses', () async {
      final client = _routedClient({
        'world.openfoodfacts.org': _openFactsMiss(),
        'world.openbeautyfacts.org':
            _openFactsHit('Face Cream', ['en:skin-care']),
        'world.openproductsfacts.org': _openFactsMiss(),
      });
      final draft = await ProductLookupService.lookup('111', client: client);
      expect(draft?.name, 'Face Cream');
      expect(draft?.suggestedCategory, 'Personal Care');
    });

    test('returns Open Products Facts result when Food and Beauty miss', () async {
      final client = _routedClient({
        'world.openfoodfacts.org': _openFactsMiss(),
        'world.openbeautyfacts.org': _openFactsMiss(),
        'world.openproductsfacts.org':
            _openFactsHit('Dish Soap', ['en:cleaning-products']),
      });
      final draft = await ProductLookupService.lookup('222', client: client);
      expect(draft?.name, 'Dish Soap');
      expect(draft?.suggestedCategory, 'Cleaning & Household');
    });

    test('returns UPC Item DB result when all Open*Facts miss', () async {
      final client = _routedClient({
        'world.openfoodfacts.org': _openFactsMiss(),
        'world.openbeautyfacts.org': _openFactsMiss(),
        'world.openproductsfacts.org': _openFactsMiss(),
        'api.upcitemdb.com': _upcHit('USB-C Cable', 'Electronics > Cables'),
      });
      final draft = await ProductLookupService.lookup('333', client: client);
      expect(draft?.name, 'USB-C Cable');
      expect(draft?.suggestedCategory, 'Electronics');
    });

    test('returns null when all four APIs miss', () async {
      final client = _routedClient({
        'world.openfoodfacts.org': _openFactsMiss(),
        'world.openbeautyfacts.org': _openFactsMiss(),
        'world.openproductsfacts.org': _openFactsMiss(),
        'api.upcitemdb.com': _upcMiss(),
      });
      final draft = await ProductLookupService.lookup('000', client: client);
      expect(draft, isNull);
    });

    test('does not call later APIs when first one succeeds', () async {
      int callCount = 0;
      final client = MockClient((req) async {
        callCount++;
        if (req.url.host == 'world.openfoodfacts.org') {
          return http.Response(
              jsonEncode(_openFactsHit('Bread', ['en:breads'])), 200);
        }
        return http.Response('{}', 404);
      });
      await ProductLookupService.lookup('444', client: client);
      expect(callCount, 1);
    });
  });

  // ── UPC Item DB parsing ───────────────────────────────────────────────────

  group('ProductLookupService.lookup — UPC Item DB parsing', () {
    http.Client upcOnly(Map<String, dynamic> upcBody) => _routedClient({
          'world.openfoodfacts.org': _openFactsMiss(),
          'world.openbeautyfacts.org': _openFactsMiss(),
          'world.openproductsfacts.org': _openFactsMiss(),
          'api.upcitemdb.com': upcBody,
        });

    test('parses title from UPC response', () async {
      final draft = await ProductLookupService.lookup(
        '555', client: upcOnly(_upcHit('Wireless Mouse', 'Electronics')));
      expect(draft?.name, 'Wireless Mouse');
    });

    test('maps UPC category path to Electronics', () async {
      final draft = await ProductLookupService.lookup(
        '556', client: upcOnly(_upcHit('Laptop', 'Electronics > Computers > Laptops')));
      expect(draft?.suggestedCategory, 'Electronics');
    });

    test('maps UPC category to Office', () async {
      final draft = await ProductLookupService.lookup(
        '557', client: upcOnly(_upcHit('Ballpoint Pen', 'Office Products > Pens')));
      expect(draft?.suggestedCategory, 'Office');
    });

    test('returns null when UPC items list is empty', () async {
      final draft = await ProductLookupService.lookup(
        '558', client: upcOnly(_upcMiss()));
      expect(draft, isNull);
    });
  });

  // ── mapCategory — keyword coverage ───────────────────────────────────────

  group('ProductLookupService.mapCategory', () {
    // Open*Facts style tags
    test('dairy → Food & Drink', () =>
        expect(ProductLookupService.mapCategory(['en:dairy-products']), 'Food & Drink'));
    test('grocery → Food & Drink', () =>
        expect(ProductLookupService.mapCategory(['en:grocery']), 'Food & Drink'));
    test('cleaning → Cleaning & Household', () =>
        expect(ProductLookupService.mapCategory(['en:cleaning-products']), 'Cleaning & Household'));
    test('laundry → Cleaning & Household', () =>
        expect(ProductLookupService.mapCategory(['laundry']), 'Cleaning & Household'));
    test('hygiene → Personal Care', () =>
        expect(ProductLookupService.mapCategory(['en:hygiene']), 'Personal Care'));
    test('hair → Personal Care', () =>
        expect(ProductLookupService.mapCategory(['hair care']), 'Personal Care'));
    test('skin → Personal Care', () =>
        expect(ProductLookupService.mapCategory(['skin care']), 'Personal Care'));
    // UPC Item DB style paths
    test('Electronics > Cables → Electronics', () =>
        expect(ProductLookupService.mapCategory(['Electronics > Cables']), 'Electronics'));
    test('Office Products → Office', () =>
        expect(ProductLookupService.mapCategory(['Office Products']), 'Office'));
    test('Health & Beauty → Personal Care', () =>
        expect(ProductLookupService.mapCategory(['Health & Beauty']), 'Personal Care'));
    // Edge cases
    test('returns null for unrecognised tag', () =>
        expect(ProductLookupService.mapCategory(['en:unknown-stuff']), isNull));
    test('returns null for empty list', () =>
        expect(ProductLookupService.mapCategory([]), isNull));
    test('first matching tag wins', () =>
        expect(ProductLookupService.mapCategory(['en:beverages', 'en:cleaning']), 'Food & Drink'));
  });
}
