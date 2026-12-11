import 'package:flutter_test/flutter_test.dart';
import 'package:terragen_ph/business_profile.dart';
import 'package:terragen_ph/site_data.dart';
import 'package:terragen_ph/site_scoring.dart';

BusinessProfile _profile(String id, [String product = '']) =>
    BusinessProfile(type: businessTypeById(id), product: product);

const _weights = [40.0, 30.0, 30.0];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Infrastructure classification', () {
    InfrastructureRole? classify(
      String amenity, {
      String category = '',
      String subcategory = '',
      String? name,
      String? tags,
    }) => classifyInfrastructure(
      amenity: amenity,
      category: category,
      subcategory: subcategory.isEmpty ? amenity : subcategory,
      name: name,
      tags: tags,
    );

    test('Maps places that bring customers', () {
      expect(
        classify('clinic', tags: '{"amenity":"clinic"}')?.traffic,
        TrafficKind.health,
      );
      expect(
        classify('marketplace', tags: '{"amenity":"marketplace"}')?.traffic,
        TrafficKind.market,
      );
      expect(classify('place_of_worship')?.traffic, TrafficKind.church);
      expect(
        classify('bus_station', tags: '{"amenity":"bus_station"}')?.traffic,
        TrafficKind.terminal,
      );
      expect(
        classify('x', tags: '{"building":"industrial"}')?.traffic,
        TrafficKind.factory,
      );
    });

    test('Ignores schools, pharmacies and look-alike words', () {
      expect(classify('school', tags: '{"amenity":"school"}'), isNull);
      expect(
        classify(
          'pharmacy',
          tags: '{"amenity":"pharmacy","healthcare":"pharmacy"}',
        ),
        isNull,
      );
      expect(classify('parking', tags: '{"amenity":"parking"}'), isNull);
      expect(classify('cafe', name: 'Small bites'), isNull);
    });
  });

  group('Business rules', () {
    test('Every business type has traffic weights', () {
      for (final type in businessTypes) {
        final profile = BusinessProfile(type: type, product: '');
        expect(profile.trafficKinds, isNotEmpty, reason: type.id);
        for (final kind in TrafficKind.values) {
          expect(profile.trafficWeight(kind), inInclusiveRange(0, 1));
        }
      }
    });

    test('Weights follow the mockup for the businesses it models', () {
      final hardware = _profile('Hardware');
      expect(hardware.trafficWeight(TrafficKind.construction), 1.0);
      final pharmacy = _profile('Pharmacy');
      expect(pharmacy.trafficWeight(TrafficKind.health), 1.0);
    });
  });

  group('Heatmap', () {
    test('Sample foot-traffic points are bundled', () async {
      final city = await CityData.loadBundled();
      expect(city.trafficSources.length, greaterThan(50));
      expect({for (final s in city.trafficSources) s.kind}.length, 11);
      expect(city.trafficSources.every((s) => s.barangay.isNotEmpty), isTrue);
    });

    test('Other establishments change the heatmap', () async {
      final city = await CityData.loadBundled();
      final scorer = SiteScorer(city);
      final profile = _profile('Hardware', 'Building materials');
      final all = scorer.compute(
        schoolRadiusMeters: 500,
        useEntropy: true,
        customWeights: _weights,
        profile: profile,
      );
      final schoolsOnly = scorer.compute(
        schoolRadiusMeters: 500,
        useEntropy: true,
        customWeights: _weights,
        profile: profile,
        trafficKinds: {TrafficKind.school},
      );
      var changed = 0;
      for (var i = 0; i < all.cells.length; i++) {
        if ((all.cells[i].factors[0] - schoolsOnly.cells[i].factors[0]).abs() >
            5) {
          changed++;
        }
      }
      expect(changed, greaterThan(10));
    });

    test('Website infrastructure replaces all sample points', () async {
      final bundled = await CityData.loadBundled();
      final remote = bundled.withRemoteData({
        'map': {
          'barangays': [
            for (final entry in bundled.barangays.indexed)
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
        'listings': [],
        'infrastructure': [
          {
            'id': '1',
            'osmType': 'node',
            'osmId': '1',
            'name': 'Real church',
            'amenity': 'place_of_worship',
            'category': 'Community',
            'subcategory': 'place_of_worship',
            'latitude': 14.72,
            'longitude': 120.98,
            'tags': '{"amenity":"place_of_worship"}',
            'gridX': null,
            'gridY': null,
            'barangayId': null,
            'blockId': null,
            'gridVersion': null,
            'mappedAt': null,
            'importedAt': null,
          },
        ],
        'scoring': {
          'spatial': {
            'mode': 'entropy',
            'custom': [40, 30, 30],
            'radius': 500,
            'compFactor': 0.9,
            'lotReach': 400,
          },
        },
      });
      final churches = remote.trafficSources.where(
        (s) => s.kind == TrafficKind.church,
      );
      expect(churches.single.name, 'Real church');
      // Sample points are dropped, even for kinds the website has none of.
      expect(remote.trafficSources, hasLength(1));
      expect(
        remote.trafficSources.where((s) => s.name.contains('Sample')),
        isEmpty,
      );
    });
  });
}
