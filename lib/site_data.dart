import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/services.dart';

class CityData {
  const CityData({
    required this.projection,
    required this.barangays,
    required this.schools,
    required this.businesses,
    required this.lots,
  });

  final MapProjection projection;
  final List<Barangay> barangays;
  final List<CityPoint> schools;
  final List<FoodBusiness> businesses;
  final List<CommercialLot> lots;

  static Future<CityData> load() async {
    final json = jsonDecode(
      await rootBundle.loadString('assets/city_data.json'),
    ) as Map<String, dynamic>;
    final projection = MapProjection.fromJson(
      json['projection'] as Map<String, dynamic>,
    );
    return CityData(
      projection: projection,
      barangays: (json['boundaries'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map((item) => Barangay.fromJson(item, projection))
          .toList(),
      schools: (json['schools'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map((item) => CityPoint.fromJson(item, projection))
          .toList(),
      businesses: (json['businesses'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map((item) => FoodBusiness.fromJson(item, projection))
          .toList(),
      lots: (json['lots'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map((item) => CommercialLot.fromJson(item, projection))
          .toList(),
    );
  }

  String? barangayAt(Offset point) {
    for (final barangay in barangays) {
      if (barangay.rings.any((ring) => pointInRing(point, ring))) {
        return barangay.name;
      }
    }
    return null;
  }
}

class MapProjection {
  const MapProjection({
    required this.latitudeOrigin,
    required this.longitudeOrigin,
    required this.scale,
    required this.offsetX,
    required this.offsetY,
    required this.originX,
    required this.originY,
  });

  final double latitudeOrigin;
  final double longitudeOrigin;
  final double scale;
  final double offsetX;
  final double offsetY;
  final double originX;
  final double originY;

  factory MapProjection.fromJson(Map<String, dynamic> json) => MapProjection(
    latitudeOrigin: (json['lat0'] as num).toDouble(),
    longitudeOrigin: (json['lng0'] as num).toDouble(),
    scale: (json['scale'] as num).toDouble(),
    offsetX: (json['offsetX'] as num).toDouble(),
    offsetY: (json['offsetY'] as num).toDouble(),
    originX: (json['originX'] as num).toDouble(),
    originY: (json['originY'] as num).toDouble(),
  );

  Offset project(double latitude, double longitude) {
    final xMeters =
        (longitude - longitudeOrigin) *
        111320 *
        math.cos(latitudeOrigin * math.pi / 180);
    final yMeters = (latitudeOrigin - latitude) * 110574;
    return Offset(
      (xMeters - originX) * scale + offsetX,
      (yMeters - originY) * scale + offsetY,
    );
  }
}

class Barangay {
  const Barangay({
    required this.name,
    required this.isLarge,
    required this.label,
    required this.rings,
  });

  final String name;
  final bool isLarge;
  final Offset label;
  final List<List<Offset>> rings;

  factory Barangay.fromJson(
    Map<String, dynamic> json,
    MapProjection projection,
  ) {
    final rings = (json['rings'] as List<dynamic>)
        .map(
          (ring) => (ring as List<dynamic>).map((point) {
            final pair = (point as List<dynamic>).cast<num>();
            return projection.project(pair[0].toDouble(), pair[1].toDouble());
          }).toList(),
        )
        .toList();
    return Barangay(
      name: json['name'] as String,
      isLarge: json['isLarge'] as bool,
      label: projection.project(
        (json['labelLat'] as num).toDouble(),
        (json['labelLng'] as num).toDouble(),
      ),
      rings: rings,
    );
  }
}

class CityPoint {
  const CityPoint({
    required this.id,
    required this.name,
    required this.barangay,
    required this.location,
    required this.cellX,
    required this.cellY,
  });

  final String id;
  final String name;
  final String barangay;
  final Offset location;
  final double cellX;
  final double cellY;

  factory CityPoint.fromJson(
    Map<String, dynamic> json,
    MapProjection projection,
  ) {
    final point = projection.project(
      (json['lat'] as num).toDouble(),
      (json['lng'] as num).toDouble(),
    );
    return CityPoint(
      id: json['id'] as String,
      name: json['name'] as String,
      barangay: json['barangay'] as String,
      location: point,
      cellX: point.dx / gridCellSize,
      cellY: point.dy / gridCellSize,
    );
  }
}

class FoodBusiness extends CityPoint {
  const FoodBusiness({
    required super.id,
    required super.name,
    required super.barangay,
    required super.location,
    required super.cellX,
    required super.cellY,
    required this.type,
  });

  final String type;

  factory FoodBusiness.fromJson(
    Map<String, dynamic> json,
    MapProjection projection,
  ) {
    final point = projection.project(
      (json['lat'] as num).toDouble(),
      (json['lng'] as num).toDouble(),
    );
    return FoodBusiness(
      id: json['id'] as String,
      name: json['name'] as String,
      barangay: json['barangay'] as String,
      location: point,
      cellX: point.dx / gridCellSize,
      cellY: point.dy / gridCellSize,
      type: json['type'] as String,
    );
  }
}

class CommercialLot extends CityPoint {
  const CommercialLot({
    required super.id,
    required super.name,
    required super.barangay,
    required super.location,
    required super.cellX,
    required super.cellY,
    required this.type,
    required this.areaSqm,
    required this.rentPerMonth,
    required this.owner,
    required this.feature,
  });

  final String type;
  final int areaSqm;
  final int rentPerMonth;
  final String owner;
  final String feature;

  factory CommercialLot.fromJson(
    Map<String, dynamic> json,
    MapProjection projection,
  ) {
    final point = projection.project(
      (json['lat'] as num).toDouble(),
      (json['lng'] as num).toDouble(),
    );
    return CommercialLot(
      id: json['id'] as String,
      name: json['type'] as String,
      barangay: json['barangay'] as String,
      location: point,
      cellX: point.dx / gridCellSize,
      cellY: point.dy / gridCellSize,
      type: json['type'] as String,
      areaSqm: (json['areaSqm'] as num).toInt(),
      rentPerMonth: (json['rentPerMonth'] as num).toInt(),
      owner: json['owner'] as String,
      feature: json['feature'] as String,
    );
  }
}

bool pointInRing(Offset point, List<Offset> ring) {
  var inside = false;
  for (var i = 0, j = ring.length - 1; i < ring.length; j = i++) {
    final a = ring[i];
    final b = ring[j];
    if ((a.dy > point.dy) != (b.dy > point.dy) &&
        point.dx < (b.dx - a.dx) * (point.dy - a.dy) / (b.dy - a.dy) + a.dx) {
      inside = !inside;
    }
  }
  return inside;
}

const int gridColumns = 23;
const int gridRows = 27;
const double gridCellSize = 16.1;
const double metersPerCell = 509;
