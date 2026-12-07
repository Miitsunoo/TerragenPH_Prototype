import 'package:flutter_test/flutter_test.dart';
import 'package:terragen_ph/area_info.dart';
import 'package:terragen_ph/site_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Every listing has nearby places and eight area scores', () async {
    final city = await CityData.loadBundled();
    for (final lot in city.lots) {
      final area = AreaInfo.forLot(city, lot);
      expect(area.nearby, isNotEmpty, reason: lot.id);
      expect(area.ratings, hasLength(8), reason: lot.id);
      for (final rating in area.ratings) {
        expect(rating.score, inInclusiveRange(1, 5), reason: lot.id);
      }
      expect(area.overall, inInclusiveRange(1, 5), reason: lot.id);
      final meters = [for (final place in area.nearby) place.meters];
      expect(meters, orderedEquals([...meters]..sort()), reason: lot.id);
    }
  });

  test('Distances read in metres, then kilometres', () {
    expect(
      const NearbyPlace(name: 'A', category: 'School', meters: 52)
          .distanceLabel,
      '52 m',
    );
    expect(
      const NearbyPlace(name: 'A', category: 'School', meters: 1250)
          .distanceLabel,
      '1.3 km',
    );
  });
}
