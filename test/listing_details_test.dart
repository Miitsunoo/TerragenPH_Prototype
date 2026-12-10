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
  'businessName': 'Sample owner',
  'features': ['Parking'],
  ...extra,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Bundled listings are storefronts with full details', () async {
    final city = await CityData.loadBundled();
    expect(city.lots, hasLength(24));
    for (final lot in city.lots) {
      expect(lot.type, 'Storefront', reason: lot.id);
      expect(lot.isStorefront, isTrue);
      expect(lot.isSample, isTrue);
      // Exact address, in Valenzuela and in the lot's barangay.
      expect(lot.address, contains(lot.barangay), reason: lot.id);
      expect(lot.address, contains('Valenzuela City'), reason: lot.id);
      // Owner details.
      expect(lot.owner, isNotEmpty);
      expect(lot.email, contains('@'), reason: lot.id);
      expect(lot.contact, isNotEmpty);
      // Details and features of the space.
      expect(lot.description, isNotEmpty);
      expect(lot.features.length, greaterThanOrEqualTo(3), reason: lot.id);
      expect(
        lot.details.keys,
        containsAll(['Floors', 'Lease term', 'Advance and deposit', 'Availability']),
      );
      // The three sample pictures, in a different order per listing.
      expect(lot.photos, hasLength(3));
      expect(lot.photos.toSet(), hasLength(3));
      expect(lot.photos.every((p) => p.startsWith('assets/listings/')), isTrue);
    }
    // Some owners have social media and some do not.
    expect(city.lots.any((lot) => lot.socials.isNotEmpty), isTrue);
    expect(city.lots.any((lot) => lot.socials.isEmpty), isTrue);
    // Owners are people, and a few own several spaces.
    expect({for (final lot in city.lots) lot.owner}.length, lessThan(24));
    // Every space's first picture is one of the four pictures: the 2-storey
    // building, the roll-up shutter space, and the two other samples.
    expect(
      {for (final lot in city.lots) lot.photos.first}.length,
      4,
    );
  });

  test('Website listings carry the same details when supplied', () async {
    final bundled = await CityData.loadBundled();
    final city = bundled.withRemoteData(
      _snapshot(bundled, [
        _listing({
          'contact': '0918 000 1111',
          'email': 'owner@example.com',
          'address': '1 Sample Street, Karuhatan, Valenzuela City',
          'description': 'A corner shop-house.',
          'photoUrl': 'https://example.test/space.jpg',
        }),
      ]),
    );
    final lot = city.lots.single;
    expect(lot.contact, '0918 000 1111');
    expect(lot.email, 'owner@example.com');
    expect(lot.address, '1 Sample Street, Karuhatan, Valenzuela City');
    expect(lot.description, 'A corner shop-house.');
    expect(lot.photos, ['https://example.test/space.jpg']);
    expect(lot.features, ['Parking']);
    expect(lot.feature, 'Parking');
    expect(lot.isSample, isFalse);
  });

  test('Listings without the extra fields still load', () async {
    final bundled = await CityData.loadBundled();
    final city = bundled.withRemoteData(_snapshot(bundled, [_listing({})]));
    final lot = city.lots.single;
    expect(lot.contact, '');
    expect(lot.email, '');
    expect(lot.address, '');
    expect(lot.photos, isEmpty);
    expect(lot.socials, isEmpty);
    final other = bundled.withRemoteData(
      _snapshot(bundled, [_listing({'phone': '0999 123 4567'})]),
    );
    expect(other.lots.single.contact, '0999 123 4567');
  });

  test('Only the three kinds of space are listed', () async {
    final bundled = await CityData.loadBundled();
    final city = bundled.withRemoteData(
      _snapshot(bundled, [
        _listing({'id': 1, 'type': 'Ground-floor unit'}),
        _listing({'id': 2, 'type': 'Warehouse'}),
        _listing({'id': 3, 'type': 'Corner lot'}),
        _listing({'id': 4, 'type': 'Stall space'}),
        _listing({'id': 5, 'type': 'Kiosk'}),
      ]),
    );
    expect(listedKindsOnly, isTrue);
    expect(city.lots.map((lot) => lot.type).toList(), [
      'Ground-floor unit',
      'Warehouse',
      'Corner lot',
      'Stall space',
    ]);
  });
}
