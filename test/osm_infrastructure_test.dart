import 'package:flutter_test/flutter_test.dart';
import 'package:terragen_ph/site_context.dart';
import 'package:terragen_ph/site_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Bundled OSM export loads and classifies real factories', () async {
    final osm = await CityData.loadOsmInfrastructure();
    expect(osm.length, greaterThan(1000));
    final factories = osm.where((item) {
      final role = classifyInfrastructure(
        amenity: item['amenity'] as String,
        category: item['category'] as String,
        subcategory: item['subcategory'] as String,
        name: item['name'] as String?,
        tags: item['tags'] as String?,
      );
      return role?.traffic == TrafficKind.factory;
    });
    expect(factories, isNotEmpty);
    expect(factories.any((f) => '${f['name']}'.contains('Sample')), isFalse);
  });

  test('Website records win over OSM records with the same OSM ID', () {
    final merged = CityData.withOsmInfrastructure(
      {
        'infrastructure': [
          {'osmType': 'node', 'osmId': '1', 'name': 'Website name'},
        ],
      },
      [
        {'osmType': 'node', 'osmId': '1', 'name': 'OSM name'},
        {'osmType': 'way', 'osmId': '1', 'name': 'Other place'},
      ],
    );
    final names = [
      for (final item in merged['infrastructure'] as List) item['name'],
    ];
    expect(names, ['Website name', 'Other place']);
  });
}
