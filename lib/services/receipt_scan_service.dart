import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/scanned_item.dart';

/// Contract for barcode → product lookup backends.
abstract class BarcodeLookupService {
  Future<ScannedItem?> lookupBarcode(String barcode);
}

/// Looks up products via the Open Food Facts public API.
/// Free, no key required.
///
/// Accepts an optional [http.Client] so that tests can inject a fake client
/// instead of making real network calls.
class OpenFoodFactsService implements BarcodeLookupService {
  final http.Client _client;

  OpenFoodFactsService({http.Client? client}) : _client = client ?? http.Client();

  @override
  Future<ScannedItem?> lookupBarcode(String barcode) async {
    final url = Uri.parse(
      'https://world.openfoodfacts.org/api/v0/product/$barcode.json',
    );

    try {
      final response = await _client.get(
        url,
        headers: {
          'User-Agent': 'WhatsForDinner - Flutter - Version 1.0',
        },
      );

      if (response.statusCode != 200) return null;

      final data = json.decode(response.body) as Map<String, dynamic>;
      final status = data['status'] as int?;
      if (status != 1) return null;

      final product = data['product'] as Map<String, dynamic>?;
      if (product == null) return null;

      final name = product['product_name'] as String? ?? '';
      final brand = product['brands'] as String? ?? '';

      // Build a readable display name
      final displayName = [
        if (brand.isNotEmpty) brand,
        if (name.isNotEmpty) name,
      ].join(' — ');

      return ScannedItem(
        name: displayName.isNotEmpty ? displayName : 'Unknown product',
        quantity: '1', // pantry count — always 1 per scan, user can edit
        barcode: barcode,
      );
    } catch (e) {
      debugPrint('OpenFoodFacts lookup error: $e');
      return null;
    }
  }
}

/// Mock implementation for demos and tests.
class MockBarcodeLookupService implements BarcodeLookupService {
  @override
  Future<ScannedItem?> lookupBarcode(String barcode) async {
    await Future.delayed(const Duration(milliseconds: 800));
    return ScannedItem(
      name: 'Mock Product ($barcode)',
      quantity: '1',
      barcode: barcode,
    );
  }
}