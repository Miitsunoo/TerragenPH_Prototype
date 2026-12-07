import 'package:flutter_test/flutter_test.dart';
import 'package:terragen_ph/site_data.dart';

Map<String, dynamic> _snapshot(
  CityData city,
  List<Map<String, dynamic>> listings,
) => {
  'map': {
    'barangays': [
      for (final entry in city.barangays.indexed)
        {
          'id': entry.$1 + 1,
          'name': entry.$2.name,
          'centerX': 20,
          'centerY': 20,
        },
    ],
    'gridCells': [
      {'x': 20, 'y': 20, 'barangayId': 1},
    ],
  },
  'schools': [],
  'foodStores': [],
  'infrastructure': [],
  'listings': listings,
  'scoring': {
    'spatial': {
      'mode': 'entropy',
      'custom': [40, 30, 30],
      'radius': 500,
      'compFactor': 0.9,
      'lotReach': 400,
    },
  },
};

Map<String, dynamic> _listing(Map<String, dynamic> extra) => {
  'id': 1,
  'type': 'Shop-house',
  'x': 20.3,
  'y': 20.4,
  'barangayId': 1,
  'areaSqm': 50,
  'monthlyRent': 12000,
  'businessName': 'Sample business',
  'features': ['Parking'],
  ...extra,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Bundled available spaces list a contact for the owner', () async {
    final city = await CityData.loadBundled();
    expect(city.lots, isNotEmpty);
    expect(city.lots.every((lot) => lot.contact.isNotEmpty), isTrue);
    // The sample data has no photos, so the app draws a placeholder.
    expect(city.lots.every((lot) => lot.photoUrl == null), isTrue);
  });

  test('Website listings may carry a contact and a photo', () async {
    final bundled = await CityData.loadBundled();
    final city = bundled.withRemoteData(
      _snapshot(bundled, [
        _listing({
          'contact': '0918 000 1111',
          'photoUrl': 'https://example.test/space.jpg',
        }),
      ]),
    );
    expect(city.lots.single.contact, '0918 000 1111');
    expect(city.lots.single.photoUrl, 'https://example.test/space.jpg');
  });

  test('Listings without those fields still load', () async {
    final bundled = await CityData.loadBundled();
    final city = bundled.withRemoteData(_snapshot(bundled, [_listing({})]));
    expect(city.lots.single.contact, '');
    expect(city.lots.single.photoUrl, '');
    final other = bundled.withRemoteData(
      _snapshot(bundled, [_listing({'phone': '0999 123 4567'})]),
    );
    expect(other.lots.single.contact, '0999 123 4567');
  });
}
