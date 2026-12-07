import 'package:flutter_test/flutter_test.dart';
import 'package:terragen_ph/business_profile.dart';
import 'package:terragen_ph/site_data.dart';
import 'package:terragen_ph/site_scoring.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Entropy scoring ranks Valenzuela grid cells and normalizes weights',
    () async {
      final city = await CityData.loadBundled();
      final result = SiteScorer(city).compute(
        schoolRadiusMeters: 500,
        useEntropy: true,
        customWeights: [40, 30, 30],
      );

      expect(city.barangays, hasLength(33));
      expect(result.cells, isNotEmpty);
      expect(result.cells.every((cell) => cell.zone.isNotEmpty), isTrue);
      expect(result.rank().first.score, 100);
      expect(result.weights.reduce((a, b) => a + b), closeTo(1, 0.000001));
    },
  );

  test('Custom factor priorities are normalized before scoring', () async {
    final city = await CityData.loadBundled();
    final result = SiteScorer(city).compute(
      schoolRadiusMeters: 500,
      useEntropy: false,
      customWeights: [80, 10, 10],
    );

    expect(result.weights, [0.8, 0.1, 0.1]);
    expect(result.rank(byLots: true), isNotEmpty);
  });

  test('Business type and product change the heatmap', () async {
    final city = await CityData.loadBundled();
    final scorer = SiteScorer(city);
    final base = scorer.compute(
      schoolRadiusMeters: 500,
      useEntropy: true,
      customWeights: [40, 30, 30],
    );
    final milkTea = scorer.compute(
      schoolRadiusMeters: 500,
      useEntropy: true,
      customWeights: [40, 30, 30],
      profile: BusinessProfile(
        type: businessTypeById('Cafe'),
        product: 'Milk tea',
      ),
    );

    var changed = 0;
    for (var i = 0; i < base.cells.length; i++) {
      if ((base.cells[i].heat - milkTea.cells[i].heat).abs() > 0.001) {
        changed++;
      }
    }
    expect(changed, greaterThan(base.cells.length ~/ 2));
    expect(milkTea.rank().first.score, 100);
    expect(milkTea.weights.reduce((a, b) => a + b), closeTo(1, 0.000001));
    // A student-heavy product counts schools more than a product students
    // rarely buy.
    final hardware = BusinessProfile(
      type: businessTypeById('Hardware'),
      product: 'Building materials',
    );
    expect(
      BusinessProfile(
        type: businessTypeById('Cafe'),
        product: 'Milk tea',
      ).schoolSourceWeight,
      greaterThan(hardware.schoolSourceWeight),
    );
  });

  test('A preferred barangay puts the top pick inside it', () async {
    final city = await CityData.loadBundled();
    final scorer = SiteScorer(city);
    final profile = BusinessProfile(
      type: businessTypeById('Bakery'),
      product: 'Pandesal & bread',
    );
    final open = scorer.compute(
      schoolRadiusMeters: 500,
      useEntropy: true,
      customWeights: [40, 30, 30],
      profile: profile,
    );
    expect(open.focusBarangay, isNull);

    for (final zone in {for (final cell in open.cells) cell.zone}) {
      final focused = scorer.compute(
        schoolRadiusMeters: 500,
        useEntropy: true,
        customWeights: [40, 30, 30],
        profile: BusinessProfile(
          type: profile.type,
          product: profile.product,
          barangay: zone,
        ),
      );
      final top = focused.rank().first;
      expect(focused.focusBarangay, zone);
      expect(top.zone, zone, reason: 'top pick for $zone');
      expect(top.score, 100);
      expect(
        focused.cells
            .where((cell) => cell.zone != zone)
            .every((cell) => cell.score <= 60),
        isTrue,
        reason: 'blocks outside $zone stay dimmer',
      );
    }
  });

  test(
    'A barangay without its own block falls back to its nearest blocks',
    () async {
      final city = await CityData.loadBundled();
      final scorer = SiteScorer(city);
      final unfocused = scorer.compute(
        schoolRadiusMeters: 500,
        useEntropy: true,
        customWeights: [40, 30, 30],
      );
      final withBlocks = {for (final cell in unfocused.cells) cell.zone};
      final empty = city.barangays
          .map((barangay) => barangay.name)
          .where((name) => !withBlocks.contains(name))
          .toList();
      expect(empty, isNotEmpty);

      for (final name in empty) {
        final focused = scorer.compute(
          schoolRadiusMeters: 500,
          useEntropy: true,
          customWeights: [40, 30, 30],
          profile: BusinessProfile(
            type: businessTypeById('Eatery'),
            product: 'Silog breakfast',
            barangay: name,
          ),
        );
        final top = focused.rank().first;
        expect(top.score, 100);
        // Within about three blocks of the barangay.
        expect(top.fit, greaterThan(0.25), reason: 'top pick for $name');
      }
    },
  );

  test('Business profile rules', () {
    final milkTea = BusinessProfile(
      type: businessTypeById('Cafe'),
      product: 'milk',
    );
    expect(milkTea.hasLocation, isFalse);
    expect(milkTea.matchedProduct?.name, 'Milk tea');
    expect(milkTea.studentDemandLabel, 'High');
    expect(milkTea.competitorWeight('Milk tea shop'), 1.0);
    expect(milkTea.competitorWeight('Bakery'), lessThan(0.5));
    expect(milkTea.isDirectCompetitor('Milk tea shop'), isTrue);
    expect(milkTea.isDirectCompetitor('Bakery'), isFalse);
    // Website records use a generic store type and count fully.
    expect(milkTea.competitorWeight('Food store'), 1.0);
    // The prototype lists storefronts only, so every space fits for now.
    expect(milkTea.lotWeight('Storefront'), 1.0);
    expect(milkTea.lotWeight('Shop-house'), 1.0);

    // The space-type weighting still works for a type that names its spaces.
    const picky = BusinessType(
      id: 'Picky',
      label: 'Picky',
      category: BusinessCategory.retail,
      preferredLots: {'Stall space'},
      products: [],
    );
    final pickyProfile = BusinessProfile(type: picky, product: 'x');
    expect(pickyProfile.lotWeight('Stall space'), 1.0);
    expect(pickyProfile.lotWeight('Shop-house'), lessThan(1.0));

    final custom = BusinessProfile(
      type: businessTypeById(otherBusinessId),
      product: 'Anything',
      barangay: '',
    );
    expect(custom.hasLocation, isFalse);
    expect(custom.matchedProduct, isNull);
    expect(custom.isDirectCompetitor('Bakery'), isFalse);
  });

  test(
    'Website bootstrap replaces bundled points and maps barangay aliases',
    () async {
      final bundled = await CityData.loadBundled();
      final remoteBarangays = bundled.barangays.indexed.map((entry) {
        final (index, barangay) = entry;
        final name = switch (barangay.name) {
          'Gen. T. de Leon' => 'Hen. T. de Leon',
          'Veinte Reales' => 'Viente Reales',
          'Pulo' => 'Polo',
          _ => barangay.name,
        };
        return {'id': index + 1, 'name': name, 'centerX': 20, 'centerY': 20};
      }).toList();
      final remote = bundled.withRemoteData({
        'map': {
          'barangays': remoteBarangays,
          'gridCells': [
            {'x': 20, 'y': 20, 'barangayId': 1},
          ],
        },
        'schools': [
          {
            'id': 12,
            'name': 'Website school',
            'x': 20.1,
            'y': 20.2,
            'barangayId': null,
          },
        ],
        'foodStores': [
          {
            'id': 13,
            'name': 'Website store',
            'x': 20.2,
            'y': 20.3,
            'barangayId': 1,
          },
        ],
        'infrastructure': [
          {
            'id': '21',
            'osmType': 'node',
            'osmId': '998877',
            'name': 'Public clinic',
            'amenity': 'clinic',
            'category': 'Health & Wellness',
            'subcategory': 'clinic',
            'latitude': 14.72,
            'longitude': 120.98,
            'tags': '{"amenity":"clinic"}',
            'gridX': null,
            'gridY': null,
            'barangayId': null,
            'blockId': null,
            'gridVersion': null,
            'mappedAt': null,
            'importedAt': '2026-12-04 17:11:29',
          },
        ],
        'listings': [
          {
            'id': 14,
            'type': 'Shop-house',
            'x': 20.3,
            'y': 20.4,
            'barangayId': 1,
            'areaSqm': 50,
            'monthlyRent': 12000,
            'businessName': 'Sample business',
            'features': ['Parking'],
          },
        ],
        'scoring': {
          'spatial': {
            'mode': 'custom',
            'custom': [50, 25, 25],
            'radius': 750,
            'compFactor': 0.8,
            'lotReach': 600,
          },
        },
      });

      expect(remote.schools.single.name, 'Website school');
      expect(remote.businesses.single.name, 'Website store');
      expect(remote.infrastructure.single.name, 'Public clinic');
      expect(remote.infrastructure.single.category, 'Health & Wellness');
      expect(remote.lots.single.owner, 'Sample business');
      expect(remote.lots.single.feature, 'Parking');
      expect(remote.scoringSettings.mode, 'custom');
      expect(remote.scoringSettings.customWeights, [50, 25, 25]);
      expect(remote.scoringSettings.schoolReachMeters, 750);
      expect(remote.scoringSettings.competitionReachFactor, 0.8);
      expect(remote.scoringSettings.lotReachMeters, 600);
    },
  );

  test('Catalog covers many kinds of business with consistent rules', () {
    // The 14 business types from the research walkthrough, plus "Other".
    expect(businessTypes, hasLength(15));
    expect(
      businessTypes.take(14).map((type) => type.id).toList(),
      [
        'Eatery',
        'Cafe',
        'Sari-sari store',
        'Mini grocery',
        'Bakery',
        'Pharmacy',
        'Water refilling',
        'Hardware',
        'Auto parts',
        'Office supplies',
        'Laundry',
        'Salon',
        'Electronics',
        'Pet supplies',
      ],
    );
    expect(
      businessTypes.take(14).every((type) => type.products.length >= 3),
      isTrue,
    );
    expect(businessTypes.last.id, otherBusinessId);
    expect(
      businessTypes.map((type) => type.id).toSet(),
      hasLength(businessTypes.length),
    );
    expect(
      businessTypes.map((type) => type.label).toSet(),
      hasLength(businessTypes.length),
    );
    for (final type in businessTypes) {
      expect(
        type.preferredLots.difference(knownLotTypes),
        isEmpty,
        reason: '${type.id} uses an unknown lot type',
      );
      expect(
        knownFoodTypes.containsAll(type.competitors.keys),
        isTrue,
        reason: '${type.id} lists an unknown competitor',
      );
      expect(type.defaultStudentDemand, inInclusiveRange(0, 1));
      for (final product in type.products) {
        expect(product.studentDemand, inInclusiveRange(0, 1));
      }
      if (type.category.isFood) {
        expect(type.competitors, isNotEmpty, reason: '${type.id} competitors');
      }
      expect(businessTypeById(type.id).id, type.id);
    }
    expect(businessTypeById('not a real type').id, otherBusinessId);
  });

  test('Non-food businesses treat food stores as light crowding', () {
    final pharmacy = BusinessProfile(
      type: businessTypeById('Pharmacy'),
      product: 'Medicines',
    );
    expect(pharmacy.competitorWeight('Bakery'), defaultOtherStoreWeight);
    expect(pharmacy.competitorWeight('Food store'), defaultOtherStoreWeight);
    expect(pharmacy.isDirectCompetitor('Bakery'), isFalse);
    expect(pharmacy.isDirectCompetitor('Food store'), isFalse);
    expect(pharmacy.competitorSummary, contains('food stores only'));

    final sariSari = BusinessProfile(
      type: businessTypeById('Sari-sari store'),
      product: 'Groceries & snacks',
    );
    expect(sariSari.competitorWeight('Snack stall'), 0.3);
    expect(sariSari.competitorSummary, contains('Snack stall 30%'));

    // Food businesses still count generic website records in full.
    final bakery = BusinessProfile(
      type: businessTypeById('Bakery'),
      product: 'Pandesal & bread',
    );
    expect(bakery.competitorWeight('Food store'), 1.0);
  });

  test('Business search matches labels, categories and products', () {
    expect(searchBusinessTypes(''), hasLength(businessTypes.length));
    expect(
      searchBusinessTypes('laundry').map((type) => type.id),
      contains('Laundry'),
    );
    expect(
      searchBusinessTypes('Health').map((type) => type.id),
      contains('Pharmacy'),
    );
    // Items are searchable too.
    expect(
      searchBusinessTypes('gallon').map((type) => type.id),
      contains('Water refilling'),
    );
    expect(
      searchBusinessTypes('tarpaulin').map((type) => type.id),
      contains('Office supplies'),
    );
    expect(searchBusinessTypes('zzzz-nothing'), isEmpty);
  });

  test('Every business type produces a valid heatmap', () async {
    final city = await CityData.loadBundled();
    final scorer = SiteScorer(city);
    for (final type in businessTypes) {
      final result = scorer.compute(
        schoolRadiusMeters: 500,
        useEntropy: true,
        customWeights: [40, 30, 30],
        profile: BusinessProfile(
          type: type,
          product: type.products.isEmpty
              ? 'Anything'
              : type.products.first.name,
        ),
      );
      expect(result.rank().first.score, 100, reason: type.id);
      expect(
        result.weights.reduce((a, b) => a + b),
        closeTo(1, 0.000001),
        reason: type.id,
      );
      expect(result.alternatives(), isEmpty, reason: 'no preferred location');
    }
  });

  test('A preferred barangay still gets other locations to consider', () async {
    final city = await CityData.loadBundled();
    final scorer = SiteScorer(city);
    final profile = BusinessProfile(
      type: businessTypeById('Laundry'),
      product: 'Wash & fold',
    );
    final open = scorer.compute(
      schoolRadiusMeters: 500,
      useEntropy: true,
      customWeights: [40, 30, 30],
      profile: profile,
    );
    expect(open.alternatives(), isEmpty);
    expect(open.preferredPicks(), isEmpty);

    for (final zone in {for (final cell in open.cells) cell.zone}) {
      final focused = scorer.compute(
        schoolRadiusMeters: 500,
        useEntropy: true,
        customWeights: [40, 30, 30],
        profile: BusinessProfile(
          type: profile.type,
          product: profile.product,
          barangay: zone,
        ),
      );
      final picks = focused.preferredPicks();
      final others = focused.alternatives();

      expect(picks, isNotEmpty, reason: zone);
      expect(picks.every((cell) => cell.zone == zone), isTrue, reason: zone);
      expect(picks.first.score, 100, reason: zone);

      expect(others, isNotEmpty, reason: 'alternatives to $zone');
      expect(others.length, lessThanOrEqualTo(5));
      expect(others.every((cell) => cell.zone != zone), isTrue, reason: zone);
      expect(
        others.map((cell) => cell.zone).toSet(),
        hasLength(others.length),
        reason: 'one block per barangay',
      );
      for (var i = 1; i < others.length; i++) {
        expect(
          others[i - 1].openScore,
          greaterThanOrEqualTo(others[i].openScore),
        );
      }
      for (final cell in others) {
        // City-wide score is independent of the preferred barangay.
        expect(cell.openScore, open.cell(cell.id)!.score, reason: cell.id);
        expect(cell.openScore, greaterThanOrEqualTo(40));
        expect(cell.distanceBlocks, greaterThan(0));
        // ...while the heatmap itself keeps these blocks dimmed.
        expect(
          cell.score,
          lessThanOrEqualTo(60),
          reason: 'heatmap score outside $zone',
        );
      }
    }
  });
}
