import 'dart:convert';

import 'package:http/http.dart' as http;

/// A product found on Open Food Facts, with nutrition per 100 g.
class OffProduct {
  const OffProduct({
    required this.barcode,
    required this.name,
    required this.brand,
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  final String barcode;
  final String name;
  final String brand;
  final double kcal;
  final double protein;
  final double carbs;
  final double fat;

  /// Turns one product object from the API into an [OffProduct], or null if it has no name.
  static OffProduct? fromJson(Map<String, dynamic> json) {
    final name = (json['product_name'] as String?)?.trim() ?? '';
    if (name.isEmpty) return null;
    final n = (json['nutriments'] as Map?)?.cast<String, dynamic>() ?? const {};

    double num100(String key) => (n[key] as num?)?.toDouble() ?? 0;

    // Some products only list kilojoules.
    var kcal = num100('energy-kcal_100g');
    if (kcal == 0) kcal = num100('energy_100g') / 4.184;

    final brand = ((json['brands'] as String?) ?? '').split(',').first.trim();
    return OffProduct(
      barcode: (json['code'] as String?) ?? '',
      name: name,
      brand: brand,
      kcal: kcal,
      protein: num100('proteins_100g'),
      carbs: num100('carbohydrates_100g'),
      fat: num100('fat_100g'),
    );
  }
}

/// Searches Open Food Facts. Network errors are thrown for the caller to show.
class OpenFoodFactsClient {
  OpenFoodFactsClient([http.Client? client]) : _client = client ?? http.Client();

  final http.Client _client;

  static const _headers = {'User-Agent': 'HabitTracker/1.0 (personal habit app)'};
  static const _fields = 'code,product_name,brands,nutriments';

  Future<List<OffProduct>> search(String query) async {
    final uri = Uri.https('world.openfoodfacts.org', '/cgi/search.pl', {
      'search_terms': query,
      'search_simple': '1',
      'action': 'process',
      'json': '1',
      'page_size': '20',
      'fields': _fields,
    });
    final res = await _client.get(uri, headers: _headers).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) throw Exception('Food search failed (${res.statusCode})');
    final products = (jsonDecode(res.body) as Map<String, dynamic>)['products'] as List? ?? const [];
    return [
      for (final p in products) ?OffProduct.fromJson((p as Map).cast<String, dynamic>()),
    ];
  }

  /// The product with this barcode, or null if it isn't in the database.
  Future<OffProduct?> byBarcode(String barcode) async {
    final uri = Uri.https('world.openfoodfacts.org', '/api/v2/product/$barcode.json', {'fields': _fields});
    final res = await _client.get(uri, headers: _headers).timeout(const Duration(seconds: 15));
    if (res.statusCode == 404) return null;
    if (res.statusCode != 200) throw Exception('Lookup failed (${res.statusCode})');
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (body['status'] != 1) return null;
    final product = (body['product'] as Map).cast<String, dynamic>();
    return OffProduct.fromJson({...product, 'code': product['code'] ?? barcode});
  }
}
