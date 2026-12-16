class PropertyModel {
  final String id;
  final String title;
  final String type; // 'House', 'Apartment', 'Office', 'Land'
  final double price;
  final String address;
  final int bedrooms;
  final int bathrooms;
  final int kitchens;
  final double sqft;
  final String imageUrl;
  final bool isFeatured;
  final String ownerId;
  final double? latitude;
  final double? longitude;

  // Per-property detail lists shown as accordions on the details screen.
  // Empty means "not provided" — the section is hidden rather than filled
  // with placeholder content.
  final List<String> amenities;
  final List<String> interiorDetails;
  final List<String> constructionDetails;

  PropertyModel({
    required this.id,
    required this.title,
    required this.type,
    required this.price,
    required this.address,
    required this.bedrooms,
    required this.bathrooms,
    required this.kitchens,
    required this.sqft,
    required this.imageUrl,
    this.isFeatured = false,
    required this.ownerId,
    this.latitude,
    this.longitude,
    this.amenities = const [],
    this.interiorDetails = const [],
    this.constructionDetails = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'type': type,
      'price': price,
      'address': address,
      'bedrooms': bedrooms,
      'bathrooms': bathrooms,
      'kitchens': kitchens,
      'sqft': sqft,
      'imageUrl': imageUrl,
      'isFeatured': isFeatured,
      'ownerId': ownerId,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (amenities.isNotEmpty) 'amenities': amenities,
      if (interiorDetails.isNotEmpty) 'interiorDetails': interiorDetails,
      if (constructionDetails.isNotEmpty)
        'constructionDetails': constructionDetails,
    };
  }

  // Realtime Database may return stored lists as List or as a Map with
  // numeric keys; accept both (and absence) so older documents still parse.
  static List<String> _stringList(dynamic value) {
    if (value is List) {
      return value
          .where((entry) => entry != null)
          .map((entry) => entry.toString())
          .toList();
    }
    if (value is Map) {
      final entries = value.entries.toList()
        ..sort((a, b) {
          final aIndex = int.tryParse(a.key.toString());
          final bIndex = int.tryParse(b.key.toString());
          if (aIndex != null && bIndex != null) {
            return aIndex.compareTo(bIndex);
          }
          return a.key.toString().compareTo(b.key.toString());
        });
      return entries
          .map((entry) => entry.value.toString())
          .where((entry) => entry.isNotEmpty)
          .toList();
    }
    return const [];
  }

  factory PropertyModel.fromMap(Map<String, dynamic> map, String docId) {
    return PropertyModel(
      id: docId,
      title: map['title'] ?? '',
      type: map['type'] ?? 'Apartment',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      address: map['address'] ?? '',
      bedrooms: (map['bedrooms'] as num?)?.toInt() ?? 0,
      bathrooms: (map['bathrooms'] as num?)?.toInt() ?? 0,
      kitchens: (map['kitchens'] as num?)?.toInt() ?? 0,
      sqft: (map['sqft'] as num?)?.toDouble() ?? 0.0,
      imageUrl: map['imageUrl'] ?? '',
      isFeatured: map['isFeatured'] ?? false,
      ownerId: map['ownerId'] ?? '',
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      amenities: _stringList(map['amenities']),
      interiorDetails: _stringList(map['interiorDetails']),
      constructionDetails: _stringList(map['constructionDetails']),
    );
  }
}
