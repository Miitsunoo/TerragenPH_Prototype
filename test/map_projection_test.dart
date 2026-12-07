import 'package:flutter_test/flutter_test.dart';
import 'package:terragen_ph/site_data.dart';

void main() {
  test('MapProjection round-trips geographic coordinates and grid offsets', () {
    const projection = MapProjection(
      latitudeOrigin: 14.7,
      longitudeOrigin: 120.98,
      scale: 0.031,
      offsetX: 180,
      offsetY: 210,
      originX: 120,
      originY: 80,
    );
    const latitude = 14.7052;
    const longitude = 120.9874;

    final projected = projection.project(latitude, longitude);
    final unprojected = projection.unproject(projected);

    expect(unprojected.latitude, closeTo(latitude, 1e-10));
    expect(unprojected.longitude, closeTo(longitude, 1e-10));
  });
}
