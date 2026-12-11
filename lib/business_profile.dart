/// What the user wants to open: the kind of business, the product or service
/// it will offer, and (optionally) the barangay they would like to be in.
///
/// The profile controls competitor matching, commercial-space suitability and
/// customer generating infrastructure weights. If a preferred barangay is
/// given, blocks in and near it are favoured while strong city-wide alternatives
/// remain available.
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
  /// [products] are the items to be sold. For a single item, [product] works
  /// too. Blank entries and repeats (ignoring case) are dropped.
  BusinessProfile({
    required this.type,
    String product = '',
    List<String>? products,
    this.barangay,
    Set<String> spaceTypes = const {},
  }) : products = List.unmodifiable(
         _cleanItems(products ?? (product.trim().isEmpty ? const [] : [product])),
       ),
       spaceTypes = Set.unmodifiable(spaceTypes);

  final BusinessType type;

  /// The items to be sold: each is free text or one of
  /// [BusinessType.products].
  final List<String> products;

  /// The items as one line, for code that wants a single value.
  String get product => products.join(', ');

  /// Preferred barangay. Null or empty means "anywhere in Valenzuela".
  final String? barangay;

  bool get hasLocation => barangay != null && barangay!.isNotEmpty;

  /// The kinds of space the user wants ([spaceTypeOptions]). Empty means any.
  final Set<String> spaceTypes;

  bool get hasSpacePreference => spaceTypes.isNotEmpty;

  /// "Storefront, Stall / kiosk", or "Any space".
  String get spaceLabel => spaceTypes.isEmpty
      ? 'Any space'
      : [
          for (final option in spaceTypeOptions)
            if (spaceTypes.contains(option)) option,
        ].join(', ');

  /// True when a listing of these [listingSpaceTypes] (from [spaceTypesOf])
  /// suits the user. Listings that could not be classified are kept so
  /// nothing is hidden by mistake.
  bool acceptsSpace(Set<String> listingSpaceTypes) =>
      spaceTypes.isEmpty ||
      listingSpaceTypes.isEmpty ||
      listingSpaceTypes.any(spaceTypes.contains);

  /// The product option that [item] matches, if any.
  ProductOption? _optionFor(String item) {
    final text = item.trim().toLowerCase();
    if (text.isEmpty) return null;
    for (final option in type.products) {
      final name = option.name.toLowerCase();
      if (name == text || name.contains(text) || text.contains(name)) {
        return option;
      }
    }
    return null;
  }

  /// The known product options among the items, in item order.
  List<ProductOption> get matchedProducts => [
    for (final item in products)
      if (_optionFor(item) case final option?) option,
  ];

  /// The first item that matches a known product option, if any.
  ProductOption? get matchedProduct {
    final matched = matchedProducts;
    return matched.isEmpty ? null : matched.first;
  }

  /// True when every item recommended for the business type is being sold.
  bool get sellsAllRecommended {
    if (type.products.isEmpty) return false;
    final chosen = {for (final item in products) item.toLowerCase()};
    return type.products.every(
      (option) => chosen.contains(option.name.toLowerCase()),
    );
  }

  /// Average student demand of the items (items that are not in the catalog
  /// use the type's default). With no items, the type's default.
  double get studentDemand {
    if (products.isEmpty) return type.defaultStudentDemand;
    final total = products.fold<double>(
      0,
      (sum, item) =>
          sum + (_optionFor(item)?.studentDemand ?? type.defaultStudentDemand),
    );
    return total / products.length;
  }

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
  double competitorWeight(String storeType, [String itemsSold = '']) {
    String normalize(String value) => value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
    final key = normalize(storeType);
    final offered = itemsSold.split(RegExp(r'[,;\\n]')).map(normalize).where((v) => v.isNotEmpty).toSet();
    if (!type.isOther && products.any((p) => offered.contains(normalize(p)))) return 1.0;
    for (final candidate in businessTypes) {
      if (key == normalize(candidate.id) || key == normalize(candidate.label)) {
        if (candidate.id == type.id && !type.isOther) return 1.0;
        if (!candidate.category.isFood) return type.otherStoreWeight;
      }
    }
    for (final known in knownFoodTypes) {
      if (key == normalize(known)) { storeType = known; break; }
    }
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
    return hasLocation ? '$offerLabel · near $barangay' : offerLabel;
  }

  /// What is sold, as short text: "Milk tea", "Milk tea, Iced coffee",
  /// "Milk tea, Iced coffee +2 more" or "All items".
  String get itemsLabel {
    if (products.isEmpty) return '';
    if (sellsAllRecommended && products.length == type.products.length) {
      return 'All items';
    }
    if (products.length <= 2) return products.join(', ');
    return '${products.take(2).join(', ')} +${products.length - 2} more';
  }

  /// Items and business type together: "Milk tea · Café / Beverage Kiosk".
  String get offerLabel =>
      products.isEmpty ? type.label : '$itemsLabel · ${type.label}';

  BusinessProfile copyWith({
    String? product,
    List<String>? products,
    String? barangay,
    Set<String>? spaceTypes,
  }) => BusinessProfile(
    type: type,
    products: products ?? (product != null ? [product] : this.products),
    barangay: barangay ?? this.barangay,
    spaceTypes: spaceTypes ?? this.spaceTypes,
  );
}

List<String> _cleanItems(Iterable<String> items) {
  final seen = <String>{};
  return [
    for (final item in items)
      if (item.trim().isNotEmpty && seen.add(item.trim().toLowerCase()))
        item.trim(),
  ];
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
