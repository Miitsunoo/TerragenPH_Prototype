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
      expect(
        classify('place_of_worship')?.traffic,
        TrafficKind.church,
      );
      expect(
        classify('bus_station', tags: '{"amenity":"bus_station"}')?.traffic,
        TrafficKind.terminal,
      );
      expect(
        classify('x', tags: '{"building":"industrial"}')?.traffic,
        TrafficKind.factory,
      );
    });

    test('Maps hazards before traffic', () {
      expect(
        classify('x', tags: '{"landuse":"landfill"}')?.hazard,
        HazardKind.dump,
      );
      expect(
        classify('x', name: 'Sewage treatment plant')?.hazard,
        HazardKind.sewage,
      );
      expect(
        classify('x', tags: '{"building":"industrial"}', name: 'Chemical Corp')
            ?.hazard,
        HazardKind.chem,
      );
    });

    test('Ignores schools, pharmacies and look-alike words', () {
      expect(classify('school', tags: '{"amenity":"school"}'), isNull);
      expect(classify('pharmacy', tags: '{"amenity":"pharmacy","healthcare":"pharmacy"}'), isNull);
      expect(classify('parking', tags: '{"amenity":"parking"}'), isNull);
      expect(classify('cafe', name: 'Small bites'), isNull);
    });
  });

  group('Business rules', () {
    test('Every business type has traffic weights and hazard rules', () {
      for (final type in businessTypes) {
        final profile = BusinessProfile(type: type, product: '');
        expect(profile.trafficKinds, isNotEmpty, reason: type.id);
        for (final kind in TrafficKind.values) {
          expect(profile.trafficWeight(kind), inInclusiveRange(0, 1));
        }
        expect(profile.hazardKinds, isNotEmpty, reason: type.id);
      }
    });

    test('Weights follow the mockup for the businesses it models', () {
      final hardware = _profile('Hardware');
      expect(hardware.trafficWeight(TrafficKind.construction), 1.0);
      final pharmacy = _profile('Pharmacy');
      expect(pharmacy.trafficWeight(TrafficKind.health), 1.0);
      expect(pharmacy.hazardRules[HazardKind.sewage]!.unsuitableWithin, 0);
      expect(pharmacy.hazardRules[HazardKind.sewage]!.cautionWithin, 250);
      expect(
        _profile('Carinderia').hazardRules[HazardKind.dump]!.unsuitableWithin,
        250,
      );
      expect(hardware.hazardRules[HazardKind.sewage]!.isActive, isFalse);
    });
  });

  group('Safety assessment', () {
    final rules = _profile('Carinderia').hazardRules;

    test('Rules out blocks inside the unsuitable distance', () {
      final result = assessSafety(
        rules,
        (kind) => kind == HazardKind.dump ? 204 : double.infinity,
      );
      expect(result.isUnsuitable, isTrue);
      expect(result.findings.single.meters, 200);
      expect(result.reasons.single, contains('keep 250 m or more'));
    });

    test('Warns inside the caution distance and is clear beyond it', () {
      final caution = assessSafety(
        rules,
        (kind) => kind == HazardKind.sewage ? 300 : double.infinity,
      );
      expect(caution.isCaution, isTrue);
      expect(caution.reasons.single, contains('nearby, about 300 m away'));
      final clear = assessSafety(rules, (kind) => 900);
      expect(clear.level, SafetyLevel.clear);
      expect(clear.findings, isEmpty);
    });

    test('Severe findings are listed first', () {
      final result = assessSafety(
        rules,
        (kind) => kind == HazardKind.flood ? 100 : 380,
      );
      expect(result.isUnsuitable, isTrue);
      expect(result.findings.first.severe, isTrue);
    });
  });

  group('Heatmap', () {
    test('Sample foot-traffic and hazard points are bundled', () async {
      final city = await CityData.loadBundled();
      expect(city.trafficSources.length, greaterThan(50));
      expect({for (final s in city.trafficSources) s.kind}.length, 11);
      expect({for (final h in city.hazards) h.kind}, hasLength(HazardKind.values.length));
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
      // Without a business only schools count, as before.
      final plain = scorer.compute(
        schoolRadiusMeters: 500,
        useEntropy: true,
        customWeights: _weights,
      );
      expect(plain.hazardScreening, isFalse);
      expect(plain.unsuitableCount, 0);
    });

    test('Hazard screening rules out and flags blocks near hazards', () async {
      final city = await CityData.loadBundled();
      final scorer = SiteScorer(city);
      final profile = _profile('Carinderia', 'Lunch sets');
      final on = scorer.compute(
        schoolRadiusMeters: 500,
        useEntropy: true,
        customWeights: _weights,
        profile: profile,
      );
      final off = scorer.compute(
        schoolRadiusMeters: 500,
        useEntropy: true,
        customWeights: _weights,
        profile: profile,
        hazardScreening: false,
      );
      expect(on.hazardScreening, isTrue);
      expect(on.unsuitableCount, greaterThan(0));
      expect(off.unsuitableCount, 0);
      expect(
        on.cells.where((c) => c.safety.isCaution).length,
        greaterThan(0),
      );
      // Ruled-out blocks never appear in rankings and have no score.
      expect(on.rank().any((c) => c.isUnsuitable), isFalse);
      expect(on.rank(), hasLength(on.cells.length - on.unsuitableCount));
      expect(
        on.cells.where((c) => c.isUnsuitable).every((c) => c.score == 0),
        isTrue,
      );
      expect(on.rank().first.score, 100);
      expect(on.best.isUnsuitable, isFalse);
      // A block with a caution scores below its unscreened self relative to
      // the rest, never above 100.
      expect(on.cells.every((c) => c.score <= 100), isTrue);
      // A robust trade has no "keep away" distances in the sample rules.
      final hardware = scorer.compute(
        schoolRadiusMeters: 500,
        useEntropy: true,
        customWeights: _weights,
        profile: _profile('Hardware'),
      );
      expect(hardware.unsuitableCount, 0);
    });

    test('Distance to a hazard decides the safety level', () async {
      final bundled = await CityData.loadBundled();
      final probe = SiteScorer(bundled)
          .compute(
            schoolRadiusMeters: 500,
            useEntropy: true,
            customWeights: _weights,
          )
          .cells
          .first;
      final spot = bundled.schools.first;
      CityData withHazardAt(double dxBlocks) => CityData(
        projection: bundled.projection,
        barangays: bundled.barangays,
        schools: bundled.schools,
        businesses: bundled.businesses,
        infrastructure: const [],
        lots: bundled.lots,
        scoringSettings: bundled.scoringSettings,
        hazards: [
          HazardSite(
            id: 'h',
            name: 'h',
            barangay: probe.zone,
            location: spot.location,
            cellX: probe.x + 0.5 + dxBlocks,
            cellY: probe.y + 0.5,
            kind: HazardKind.dump,
          ),
        ],
      );
      SafetyLevel levelAt(double meters) => SiteScorer(withHazardAt(meters / metersPerCell))
          .compute(
            schoolRadiusMeters: 500,
            useEntropy: true,
            customWeights: _weights,
            profile: _profile('Carinderia'),
          )
          .cell(probe.id)!
          .safety
          .level;
      expect(levelAt(100), SafetyLevel.unsuitable);
      expect(levelAt(300), SafetyLevel.caution);
      expect(levelAt(600), SafetyLevel.clear);
    });

    test('Website infrastructure replaces sample points of its kind', () async {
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
      // Kinds the website has no records for keep their sample points.
      expect(
        remote.trafficSources.where((s) => s.kind == TrafficKind.market),
        isNotEmpty,
      );
      expect(remote.hazards, hasLength(bundled.hazards.length));
    });
  });
}
