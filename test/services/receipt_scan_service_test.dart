import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart'; // MockClient lives here
import 'package:whats_for_dinner/models/scanned_item.dart';
import 'package:whats_for_dinner/services/receipt_scan_service.dart';

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

/// Builds a fake [http.Response] that mimics the Open Food Facts API shape.
///
/// [status] is the Open Food Facts status field (1 = found, 0 = not found),
/// not the HTTP status code. [httpCode] controls the HTTP status code.
http.Response _makeResponse({
  int httpCode = 200,
  int offStatus = 1,
  String? productName,
  String? brand,
  bool omitProduct = false,
}) {
  final Map<String, dynamic> body = <String, dynamic>{'status': offStatus};

  if (!omitProduct) {
    body['product'] = <String, String>{
      'product_name': ?productName,
      'brands': ?brand,
    };
  }

  return http.Response(json.encode(body), httpCode);
}

/// Creates an [OpenFoodFactsService] whose HTTP calls are intercepted by
/// [handler] — no network required.
OpenFoodFactsService _serviceWith(
  Future<http.Response> Function(http.Request) handler,
) {
  return OpenFoodFactsService(client: MockClient(handler));
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  group('OpenFoodFactsService', () {
    const String barcode = '5449000000996';

    // ── Display name logic ────────────────────────────────────────────────

    test(
      'builds "Brand — Name" when both brand and product name are present',
      () async {
        final OpenFoodFactsService service = _serviceWith(
          (_) async =>
              _makeResponse(productName: 'Classic Cola', brand: 'BrandCo'),
        );

        final ScannedItem? result = await service.lookupBarcode(barcode);

        expect(result, isNotNull);
        expect(result!.name, 'BrandCo — Classic Cola');
      },
    );

    test('uses only product name when brand is empty', () async {
      final OpenFoodFactsService service = _serviceWith(
        (_) async => _makeResponse(productName: 'Plain Water', brand: ''),
      );

      final ScannedItem? result = await service.lookupBarcode(barcode);

      expect(result!.name, 'Plain Water');
    });

    test('uses only brand when product name is empty', () async {
      final OpenFoodFactsService service = _serviceWith(
        (_) async => _makeResponse(productName: '', brand: 'SomeBrand'),
      );

      final ScannedItem? result = await service.lookupBarcode(barcode);

      expect(result!.name, 'SomeBrand');
    });

    test(
      'falls back to "Unknown product" when both brand and name are empty',
      () async {
        final OpenFoodFactsService service = _serviceWith(
          (_) async => _makeResponse(productName: '', brand: ''),
        );

        final ScannedItem? result = await service.lookupBarcode(barcode);

        expect(result!.name, 'Unknown product');
      },
    );

    test(
      'falls back to "Unknown product" when name fields are absent',
      () async {
        // Neither product_name nor brands key is present in the product map
        final OpenFoodFactsService service = _serviceWith(
          (_) async => _makeResponse(),
        );

        final ScannedItem? result = await service.lookupBarcode(barcode);

        expect(result!.name, 'Unknown product');
      },
    );

    // ── Returned item structure ───────────────────────────────────────────

    test('quantity is always "1" regardless of product data', () async {
      final OpenFoodFactsService service = _serviceWith(
        (_) async => _makeResponse(productName: 'Juice', brand: 'FreshCo'),
      );

      final ScannedItem? result = await service.lookupBarcode(barcode);

      expect(result!.quantity, '1');
    });

    test(
      'barcode field on returned item matches the queried barcode',
      () async {
        final OpenFoodFactsService service = _serviceWith(
          (_) async => _makeResponse(productName: 'Juice', brand: 'FreshCo'),
        );

        final ScannedItem? result = await service.lookupBarcode(barcode);

        expect(result!.barcode, barcode);
      },
    );

    // ── API failure cases ─────────────────────────────────────────────────

    test('returns null when HTTP status is not 200', () async {
      final OpenFoodFactsService service = _serviceWith(
        (_) async => _makeResponse(httpCode: 404),
      );

      final ScannedItem? result = await service.lookupBarcode(barcode);

      expect(result, isNull);
    });

    test(
      'returns null when OFF status field is 0 (product not in database)',
      () async {
        final OpenFoodFactsService service = _serviceWith(
          (_) async => _makeResponse(offStatus: 0),
        );

        final ScannedItem? result = await service.lookupBarcode(barcode);

        expect(result, isNull);
      },
    );

    test(
      'returns null when the product key is missing from the response',
      () async {
        final OpenFoodFactsService service = _serviceWith(
          (_) async => _makeResponse(omitProduct: true),
        );

        final ScannedItem? result = await service.lookupBarcode(barcode);

        expect(result, isNull);
      },
    );

    test('returns null when the response body is not valid JSON', () async {
      final OpenFoodFactsService service = _serviceWith(
        (_) async => http.Response('not json at all }{', 200),
      );

      final ScannedItem? result = await service.lookupBarcode(barcode);

      expect(result, isNull);
    });

    test(
      'returns null when the HTTP call throws (e.g. no connectivity)',
      () async {
        final OpenFoodFactsService service = _serviceWith(
          (_) async => throw Exception('No network'),
        );

        final ScannedItem? result = await service.lookupBarcode(barcode);

        expect(result, isNull);
      },
    );
  });

  group('MockBarcodeLookupService', () {
    test('lookupBarcode returns mock product after delay', () async {
      final MockBarcodeLookupService service = MockBarcodeLookupService();

      final ScannedItem? result = await service.lookupBarcode('123456');

      expect(result, isNotNull);
      expect(result!.name, contains('123456'));
      expect(result.quantity, '1');
      expect(result.barcode, '123456');
    });
  });
}
