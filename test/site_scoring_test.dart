import 'package:flutter_test/flutter_test.dart';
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
      expect(remote.lots.single.owner, 'Sample business');
      expect(remote.lots.single.feature, 'Parking');
      expect(remote.scoringSettings.mode, 'custom');
      expect(remote.scoringSettings.customWeights, [50, 25, 25]);
      expect(remote.scoringSettings.schoolReachMeters, 750);
      expect(remote.scoringSettings.competitionReachFactor, 0.8);
      expect(remote.scoringSettings.lotReachMeters, 600);
    },
  );
}
