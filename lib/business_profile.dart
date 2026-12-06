/// What the user wants to open: the kind of business, the product or service
/// it will offer, and (optionally) the barangay they would like to be in.
///
/// The profile changes the heatmap in four ways (see `SiteScorer.compute`):
///  * which stores count as real competition,
///  * which commercial-space types are a good fit,
///  * which places bring customers (schools count by the product's student
///    demand; markets, factories, churches, terminals and so on count by the
///    business type), and
///  * how close a hazard (dumpsite, sewage, chemical plant, flood-prone area)
///    can be before a block is ruled out or flagged.
/// If a preferred barangay is given, blocks in and near it are favoured, and
/// the scorer still reports strong alternatives elsewhere in the city.
library;

import 'business_types.dart';
import 'business_catalog.dart';
import 'site_context.dart';

export 'business_catalog.dart';
export 'business_types.dart';
export 'site_context.dart';

const double _unrelatedCompetitorWeight = 0.15;
const double _otherCompetitorWeight = 0.6;
const double _lessSuitedLotWeight = 0.6;

class BusinessProfile {
  const BusinessProfile({
    required this.type,
    required this.product,
    this.barangay,
  });

  final BusinessType type;

  /// Free text or one of [BusinessType.products].
  final String product;

  /// Preferred barangay. Null or empty means "anywhere in Valenzuela".
  final String? barangay;

  bool get hasLocation => barangay != null && barangay!.isNotEmpty;

  /// The matching product option, if the typed text matches a known product.
  ProductOption? get matchedProduct {
    final text = product.trim().toLowerCase();
    if (text.isEmpty) return null;
    for (final option in type.products) {
      final name = option.name.toLowerCase();
      if (name == text || name.contains(text) || text.contains(name)) {
        return option;
      }
    }
    return null;
  }

  double get studentDemand =>
      matchedProduct?.studentDemand ?? type.defaultStudentDemand;

  /// How much a school brings customers to this business, 0..1. This is the
  /// product's student demand, so a student-heavy product leans on schools
  /// and a product students rarely buy leans on other places instead.
  double get schoolSourceWeight => studentDemand;

  /// How much a place of [kind] brings customers to this business, 0..1.
  double trafficWeight(TrafficKind kind) => kind == TrafficKind.school
      ? schoolSourceWeight
      : (trafficWeightsFor(type)[kind] ?? 0);

  /// The foot-traffic sources that count for this business, strongest first.
  List<TrafficKind> get trafficKinds {
    final kinds = [
      for (final kind in TrafficKind.values)
        if (trafficWeight(kind) > 0) kind,
    ];
    kinds.sort((a, b) => trafficWeight(b).compareTo(trafficWeight(a)));
    return kinds;
  }

  /// Safe distances from hazards for this business.
  HazardRules get hazardRules => hazardRulesFor(type);

  /// Hazard kinds that have a distance rule for this business.
  List<HazardKind> get hazardKinds => [
    for (final kind in HazardKind.values)
      if (hazardRules[kind]?.isActive ?? false) kind,
  ];

  String get studentDemandLabel {
    if (studentDemand >= 0.8) return 'High';
    if (studentDemand >= 0.55) return 'Medium';
    return 'Low';
  }

  /// How strongly a store of [storeType] competes with this business.
  ///
  /// Store types the type lists explicitly use that weight. Generic website
  /// records ("Food store") count fully for food businesses and at
  /// [BusinessType.otherStoreWeight] for everything else. Other known food
  /// types count lightly.
  double competitorWeight(String storeType) {
    if (type.isOther) {
      return knownFoodTypes.contains(storeType) ? _otherCompetitorWeight : 1.0;
    }
    final listed = type.competitors[storeType];
    if (listed != null) return listed;
    if (!knownFoodTypes.contains(storeType)) {
      return type.category.isFood ? 1.0 : type.otherStoreWeight;
    }
    return type.category.isFood
        ? _unrelatedCompetitorWeight
        : type.otherStoreWeight;
  }

  bool isDirectCompetitor(String storeType) =>
      !type.isOther && competitorWeight(storeType) >= 0.9;

  /// How well a commercial space of [lotType] suits this business.
  double lotWeight(String lotType) {
    if (!knownLotTypes.contains(lotType) || type.preferredLots.isEmpty) {
      return 1.0;
    }
    return type.preferredLots.contains(lotType) ? 1.0 : _lessSuitedLotWeight;
  }

  /// Plain-language description of what counts as competition.
  String get competitorSummary {
    if (type.isOther) return 'All stores, at a moderate level';
    final listed = (type.competitors.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value)));
    final parts = [
      for (final entry in listed)
        '${entry.key} ${(entry.value * 100).round()}%',
    ];
    if (type.category.isFood) return parts.join(', ');
    final general =
        'other stores ${(type.otherStoreWeight * 100).round()}% as general '
        'crowding (the sample data lists food stores only)';
    return parts.isEmpty ? 'Only $general' : '${parts.join(', ')}; $general';
  }

  /// Plain-language list of what brings customers, strongest first.
  String get trafficSummary => [
    for (final kind in trafficKinds.take(5))
      '${_capitalize(kind.plural)} ${(trafficWeight(kind) * 100).round()}%',
  ].join(', ');

  String get summary {
    final base = product.trim().isEmpty
        ? type.label
        : '${product.trim()} · ${type.label}';
    return hasLocation ? '$base · near $barangay' : base;
  }

  BusinessProfile copyWith({String? product, String? barangay}) =>
      BusinessProfile(
        type: type,
        product: product ?? this.product,
        barangay: barangay ?? this.barangay,
      );
}

String _capitalize(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

/// Business types matching [query] (label, category or product names), in
/// catalog order. An empty query matches everything.
List<BusinessType> searchBusinessTypes(String query) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) return businessTypes;
  return [
    for (final type in businessTypes)
      if (type.label.toLowerCase().contains(needle) ||
          type.category.label.toLowerCase().contains(needle) ||
          type.products.any(
            (product) => product.name.toLowerCase().contains(needle),
          ))
        type,
  ];
}
