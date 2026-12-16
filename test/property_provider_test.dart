import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reale_state/providers/property_provider.dart';

Future<PropertyProvider> _loadedProvider() async {
  final provider = PropertyProvider();
  // The constructor kicks off an async fetch; wait for it to settle.
  // In tests there is no Firebase app, so DatabaseService falls back
  // to its built-in mock catalogue (prices 150000–780000 TND).
  for (var i = 0; i < 100 && provider.isLoading; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
  return provider;
}

void main() {
  group('PropertyProvider price filter bounds', () {
    test('bounds are derived from catalogue prices', () async {
      final provider = await _loadedProvider();

      expect(provider.properties, isNotEmpty);
      expect(provider.priceBounds.start, 150000);
      expect(provider.priceBounds.end, 780000);
      expect(provider.filterPriceRange, provider.priceBounds);
    });

    test(
        'applying the default (full) price range keeps every listing '
        '(regression: old 3000–10000 TND default filtered out all)', () async {
      final provider = await _loadedProvider();
      final total = provider.properties.length;

      provider.setFilterPriceRange(provider.priceBounds);
      await provider.applyFilters();

      expect(provider.properties.length, total);
    });

    test('a narrowed range keeps only listings inside it', () async {
      final provider = await _loadedProvider();

      provider.setFilterPriceRange(const RangeValues(200000, 300000));
      await provider.applyFilters();

      expect(provider.properties, isNotEmpty);
      expect(
        provider.properties
            .every((p) => p.price >= 200000 && p.price <= 300000),
        isTrue,
      );
    });
  });
}
