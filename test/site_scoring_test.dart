import 'package:flutter_test/flutter_test.dart';
import 'package:terragen_ph/site_data.dart';
import 'package:terragen_ph/site_scoring.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Entropy scoring ranks Valenzuela grid cells and normalizes weights',
    () async {
      final city = await CityData.load();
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
    final city = await CityData.load();
    final result = SiteScorer(city).compute(
      schoolRadiusMeters: 500,
      useEntropy: false,
      customWeights: [80, 10, 10],
    );

    expect(result.weights, [0.8, 0.1, 0.1]);
    expect(result.rank(byLots: true), isNotEmpty);
  });
}
