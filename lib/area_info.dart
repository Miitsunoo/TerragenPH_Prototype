/// What is around a listing: the closest schools, hospitals, markets and other
/// places with their distance, plus an estimated 1-5 score for each everyday
/// need. The scores are computed from the prototype's place data, not from
/// resident reviews, and the screen says so.
library;

import 'dart:math' as math;

import 'site_context.dart';
import 'site_data.dart';

/// One place near a listing.
class NearbyPlace {
  const NearbyPlace({
    required this.name,
    required this.category,
    required this.meters,
  });

  final String name;
  final String category;
  final int meters;

  /// "52 m" below a kilometre, "1.2 km" above.
  String get distanceLabel =>
      meters < 1000 ? '$meters m' : '${(meters / 1000).toStringAsFixed(1)} km';
}

/// The count of everyday need establishments in an area.
class AreaRating {
  const AreaRating(this.label, this.count, [this.score = 0.0]);

  final String label;
  final int count;
  final double score;
}

class AreaInfo {
  const AreaInfo({
    required this.barangay,
    required this.nearby,
    required this.ratings,
    required this.placeCount,
  });

  /// Places shown before "View more".
  static const collapsedCount = 5;

  /// Search radius, in metres: only places this close are listed, counted
  /// and scored. Matches the 500 m radius the site scoring uses.
  static const radiusMeters = 500;

  final String barangay;

  /// Closest first.
  final List<NearbyPlace> nearby;
  final List<AreaRating> ratings;

  /// Places within [radiusMeters].
  final int placeCount;

  double get overall {
    if (ratings.isEmpty) return 0;
    final sum = ratings.fold<double>(0, (total, item) => total + item.score);
    return (sum / ratings.length * 10).round() / 10;
  }

  static const categoryByKind = <TrafficKind, String>{
    TrafficKind.health: 'Hospital or clinic',
    TrafficKind.market: 'Market',
    TrafficKind.mall: 'Mall or supermarket',
    TrafficKind.park: 'Park or plaza',
    TrafficKind.terminal: 'Transport terminal',
    TrafficKind.govt: 'Government office',
    TrafficKind.church: 'Church',
    TrafficKind.school: 'School',
  };

  /// "School", "Market", "Housing cluster": the label shown under a place.
  static String categoryLabel(TrafficKind kind) {
    final known = categoryByKind[kind];
    if (known != null) return known;
    final word = kind.singular;
    return word.isEmpty ? word : word[0].toUpperCase() + word.substring(1);
  }

  static int _metersBetween(CityPoint a, CityPoint b) {
    final dx = a.cellX - b.cellX;
    final dy = a.cellY - b.cellY;
    return (math.sqrt(dx * dx + dy * dy) * metersPerCell).round();
  }

  /// Every place in [city] within [radiusMeters] of [lot], closest first.
  static List<NearbyPlace> nearbyPlaces(CityData city, CommercialLot lot) {
    final places = <NearbyPlace>[
      for (final school in city.schools)
        NearbyPlace(
          name: cleanName(school.name),
          category: 'School',
          meters: _metersBetween(lot, school),
        ),
      for (final source in city.trafficSources)
        if (categoryByKind[source.kind] != null)
          NearbyPlace(
            name: cleanName(source.name),
            category: categoryByKind[source.kind]!,
            meters: _metersBetween(lot, source),
          ),
    ]
      ..removeWhere((p) => p.meters > radiusMeters)
      ..sort((a, b) => a.meters.compareTo(b.meters));
    return places;
  }

  /// The bundled sample names end in " (sample)" or start with "Sample".
  static String cleanName(String name) => name
      .replaceAll(RegExp(r'\s*\(sample\)\s*$', caseSensitive: false), '')
      .trim();

  /// 1.0 to 5.0 from the closest place of the wanted [categories] and how many
  /// there are within [radiusMeters].
  static double _score(List<NearbyPlace> places, Set<String> categories) {
    final matching = places.where((p) => categories.contains(p.category));
    if (matching.isEmpty) return 1;
    final nearest = matching.first.meters; // places are sorted
    final count = matching.where((p) => p.meters <= radiusMeters).length;
    final closeness = nearest <= 150
        ? 2.0
        : nearest <= 300
        ? 1.5
        : nearest <= 400
        ? 1.0
        : nearest <= radiusMeters
        ? 0.5
        : 0.0;
    final variety = math.min(2.0, count * 0.5);
    return (math.min(5.0, 1 + closeness + variety) * 10).round() / 10;
  }

  static int _count(List<NearbyPlace> places, Set<String> categories) {
    return places
        .where((p) => categories.contains(p.category) && p.meters <= radiusMeters)
        .length;
  }

  factory AreaInfo.forLot(CityData city, CommercialLot lot) {
    final nearby = nearbyPlaces(city, lot);
    final hasParking = lot.features.any(
      (feature) => feature.toLowerCase().contains('parking'),
    );
    final ratings = [
      AreaRating(
        'Transport',
        _count(nearby, {'Transport terminal'}),
        _score(nearby, {'Transport terminal'}),
      ),
      AreaRating(
        'Healthcare',
        _count(nearby, {'Hospital or clinic'}),
        _score(nearby, {'Hospital or clinic'}),
      ),
      AreaRating(
        'Education',
        _count(nearby, {'School'}),
        _score(nearby, {'School'}),
      ),
      AreaRating('Parking', hasParking ? 1 : 0, hasParking ? 4.0 : 2.5),
      AreaRating(
        'Shopping',
        _count(nearby, {'Mall or supermarket', 'Market'}),
        _score(nearby, {'Mall or supermarket', 'Market'}),
      ),
      AreaRating(
        'Grocery',
        _count(nearby, {'Market', 'Mall or supermarket'}),
        _score(nearby, {'Market', 'Mall or supermarket'}),
      ),
      AreaRating(
        'Leisure',
        _count(nearby, {'Park or plaza', 'Mall or supermarket'}),
        _score(nearby, {'Park or plaza', 'Mall or supermarket'}),
      ),
      AreaRating(
        'Parks',
        _count(nearby, {'Park or plaza'}),
        _score(nearby, {'Park or plaza'}),
      ),
    ];
    return AreaInfo(
      barangay: lot.barangay,
      nearby: nearby,
      ratings: ratings,
      placeCount: nearby.where((p) => p.meters <= radiusMeters).length,
    );
  }
}
