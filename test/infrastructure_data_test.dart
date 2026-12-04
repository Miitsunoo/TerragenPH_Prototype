import 'package:flutter_test/flutter_test.dart';
import 'package:terragen_ph/site_data.dart';

void main() {
  test('Infrastructure records retain source, OSM, tags, and mapping data', () {
    final feature = InfrastructureFeature.fromJson({
      'id': '17',
      'osmType': 'way',
      'osmId': '123456789',
      'name': null,
      'amenity': 'clinic',
      'category': 'Health & Wellness',
      'subcategory': 'clinic',
      'latitude': 14.72,
      'longitude': 120.98,
      'tags': '{"amenity":"clinic"}',
      'gridX': 12.5,
      'gridY': 8.25,
      'barangayId': 4,
      'blockId': null,
      'gridVersion': 'v1',
      'mappedAt': null,
      'importedAt': '2026-12-04 17:11:29',
    });

    expect(feature.osmId, '123456789');
    expect(feature.name, isNull);
    expect(feature.category, 'Health & Wellness');
    expect(feature.tags, '{"amenity":"clinic"}');
    expect(feature.gridX, 12.5);
    expect(feature.barangayId, 4);
    expect(feature.blockId, isNull);
    expect(feature.importedAt, '2026-12-04 17:11:29');
  });
}
