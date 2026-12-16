import 'package:flutter_test/flutter_test.dart';
import 'package:reale_state/models/property_model.dart';

PropertyModel _property(Map<String, dynamic> map) =>
    PropertyModel.fromMap(map, 'prop_test');

void main() {
  group('PropertyModel detail lists', () {
    test('parses lists stored as List', () {
      final property = _property({
        'title': 'Villa',
        'amenities': ['Pool', 'Garage'],
        'interiorDetails': ['Spa Bathroom'],
      });

      expect(property.amenities, ['Pool', 'Garage']);
      expect(property.interiorDetails, ['Spa Bathroom']);
      expect(property.constructionDetails, isEmpty);
    });

    test('parses lists stored as numeric-keyed Map (Realtime Database)',
        () {
      final property = _property({
        'title': 'Villa',
        'amenities': {'1': 'Garage', '0': 'Pool'},
        'constructionDetails': {'0': 'Built in 2023'},
      });

      expect(property.amenities, ['Pool', 'Garage']);
      expect(property.constructionDetails, ['Built in 2023']);
    });

    test('missing lists default to empty (older documents)', () {
      final property = _property({'title': 'Villa'});

      expect(property.amenities, isEmpty);
      expect(property.interiorDetails, isEmpty);
      expect(property.constructionDetails, isEmpty);
    });

    test('toMap omits empty lists and round-trips provided ones', () {
      final property = PropertyModel(
        id: 'prop_test',
        title: 'Villa',
        type: 'House',
        price: 100,
        address: 'Somewhere',
        bedrooms: 1,
        bathrooms: 1,
        kitchens: 1,
        sqft: 100,
        imageUrl: '',
        ownerId: 'owner_1',
        amenities: const ['Pool'],
      );

      final map = property.toMap();
      expect(map['amenities'], ['Pool']);
      expect(map.containsKey('interiorDetails'), isFalse);
      expect(map.containsKey('constructionDetails'), isFalse);
      expect(_property(map).amenities, ['Pool']);
    });
  });
}
