/// Rules for the two extra heatmap inputs ported from the HTML mockup:
///
///  * **Foot-traffic sources**: other establishments (markets, factories,
///    churches, terminals, offices, malls, ...) that bring customers to a
///    business. How much each kind counts depends on the business.
///  * **Hazard screening**: dumpsites, sewage, chemical plants and flood-prone
///    areas. Blocks too close to one are ruled out; blocks a little further
///    away get a caution and a lower score. The safe distance depends on the
///    business.
///
/// This file has no Flutter imports so the rules can be tested on their own.
/// All weights and distances are prototype assumptions carried over from the
/// mockup. They are not verified rules and must be checked with city zoning,
/// the health office and flood maps before anyone relies on them.
library;

import 'dart:convert';

import 'business_types.dart';

/// Kinds of places that bring customers. [school] is scored from the school
/// layer, the others from [TrafficSource] points.
enum TrafficKind {
  school('school', 'schools', 'S', 0xFF12372A),
  market('market', 'markets', 'M', 0xFFC97A1C),
  factory('factory', 'factories', 'F', 0xFF5F6B66),
  home('housing cluster', 'housing clusters', 'H', 0xFF3A7BD5),
  health('health facility', 'health facilities', '+', 0xFFC2342C),
  church('church', 'churches', 'C', 0xFF8A5FB0),
  terminal('transport terminal', 'transport terminals', 'T', 0xFF0F8B8D),
  office('office building', 'office buildings', 'O', 0xFF6B4F2A),
  mall('mall or supermarket', 'malls or supermarkets', 'B', 0xFFD4569A),
  park('park or plaza', 'parks or plazas', 'P', 0xFF4F9A3A),
  govt('government office', 'government offices', 'G', 0xFFB08A12),
  construction('construction site', 'construction sites', 'K', 0xFFE0662B);

  const TrafficKind(this.singular, this.plural, this.glyph, this.colorValue);

  final String singular;
  final String plural;

  /// One character drawn inside the map marker.
  final String glyph;

  /// ARGB colour of the marker.
  final int colorValue;

  String count(int n) => '$n ${n == 1 ? singular : plural}';
}

/// Kinds of places that make a block unsafe or unclean for a business.
enum HazardKind {
  dump('Dumpsite or waste facility', 0xFF7A4B2A),
  sewage('Sewage plant or creek', 0xFF7A3FA0),
  chem('Chemical or industrial plant', 0xFFB3382C),
  flood('Flood-prone area', 0xFF2F5FD0);

  const HazardKind(this.label, this.colorValue);

  final String label;
  final int colorValue;
}

// ---------------------------------------------------------------------------
// Foot-traffic weights
// ---------------------------------------------------------------------------

typedef _W = Map<TrafficKind, double>;

const _W _food = {
  TrafficKind.office: 0.6,
  TrafficKind.terminal: 0.6,
  TrafficKind.market: 0.5,
  TrafficKind.mall: 0.5,
  TrafficKind.factory: 0.5,
  TrafficKind.govt: 0.4,
  TrafficKind.church: 0.3,
  TrafficKind.park: 0.3,
};

/// Weights for the business types the mockup models explicitly.
const Map<String, _W> _typeWeights = {
  'Carinderia': {
    TrafficKind.factory: 1.0,
    TrafficKind.market: 0.8,
    TrafficKind.office: 0.6,
    TrafficKind.terminal: 0.5,
    TrafficKind.construction: 0.5,
    TrafficKind.govt: 0.3,
  },
  'Milk tea shop': {
    TrafficKind.mall: 0.8,
    TrafficKind.park: 0.5,
    TrafficKind.terminal: 0.5,
    TrafficKind.office: 0.4,
    TrafficKind.church: 0.2,
    TrafficKind.govt: 0.2,
  },
  'Sari-sari store': {
    TrafficKind.home: 1.0,
    TrafficKind.church: 0.3,
    TrafficKind.park: 0.3,
    TrafficKind.market: 0.3,
    TrafficKind.terminal: 0.2,
  },
  'Laundry': {
    TrafficKind.home: 1.0,
    TrafficKind.health: 0.4,
    TrafficKind.office: 0.3,
    TrafficKind.factory: 0.3,
  },
  'Pharmacy': {
    TrafficKind.health: 1.0,
    TrafficKind.home: 0.7,
    TrafficKind.market: 0.4,
    TrafficKind.terminal: 0.3,
    TrafficKind.mall: 0.3,
    TrafficKind.church: 0.2,
    TrafficKind.govt: 0.2,
  },
  'Hardware': {
    TrafficKind.construction: 1.0,
    TrafficKind.home: 0.5,
    TrafficKind.market: 0.5,
    TrafficKind.factory: 0.4,
    TrafficKind.govt: 0.2,
  },
};

/// Defaults for every other business type, by category. Prototype guesses in
/// the spirit of the mockup values above.
const Map<BusinessCategory, _W> _categoryWeights = {
  BusinessCategory.foodAndBeverage: _food,
  BusinessCategory.retail: {
    TrafficKind.home: 0.6,
    TrafficKind.market: 0.6,
    TrafficKind.terminal: 0.4,
    TrafficKind.office: 0.3,
    TrafficKind.mall: 0.3,
    TrafficKind.church: 0.3,
    TrafficKind.park: 0.2,
  },
  BusinessCategory.services: {
    TrafficKind.home: 0.6,
    TrafficKind.office: 0.5,
    TrafficKind.market: 0.3,
    TrafficKind.terminal: 0.3,
    TrafficKind.mall: 0.3,
    TrafficKind.health: 0.2,
  },
  BusinessCategory.healthAndWellness: {
    TrafficKind.health: 0.6,
    TrafficKind.home: 0.6,
    TrafficKind.office: 0.3,
    TrafficKind.mall: 0.3,
    TrafficKind.market: 0.3,
    TrafficKind.park: 0.2,
  },
  BusinessCategory.education: {
    TrafficKind.home: 0.7,
    TrafficKind.church: 0.2,
    TrafficKind.park: 0.2,
    TrafficKind.mall: 0.2,
  },
  BusinessCategory.automotive: {
    TrafficKind.terminal: 0.6,
    TrafficKind.factory: 0.5,
    TrafficKind.market: 0.4,
    TrafficKind.construction: 0.4,
    TrafficKind.home: 0.3,
    TrafficKind.mall: 0.2,
  },
  BusinessCategory.hospitality: {
    TrafficKind.terminal: 0.7,
    TrafficKind.office: 0.5,
    TrafficKind.factory: 0.5,
    TrafficKind.health: 0.5,
    TrafficKind.mall: 0.3,
    TrafficKind.govt: 0.3,
    TrafficKind.market: 0.2,
  },
  BusinessCategory.industrial: {
    TrafficKind.factory: 1.0,
    TrafficKind.construction: 0.5,
    TrafficKind.terminal: 0.4,
    TrafficKind.market: 0.3,
    TrafficKind.home: 0.2,
    TrafficKind.govt: 0.2,
  },
  BusinessCategory.entertainment: {
    TrafficKind.mall: 0.7,
    TrafficKind.home: 0.6,
    TrafficKind.park: 0.5,
    TrafficKind.terminal: 0.3,
    TrafficKind.church: 0.1,
  },
  BusinessCategory.other: {
    TrafficKind.home: 0.5,
    TrafficKind.market: 0.5,
    TrafficKind.terminal: 0.5,
    TrafficKind.office: 0.5,
    TrafficKind.mall: 0.5,
    TrafficKind.factory: 0.3,
    TrafficKind.health: 0.3,
    TrafficKind.church: 0.3,
    TrafficKind.park: 0.3,
    TrafficKind.govt: 0.3,
    TrafficKind.construction: 0.2,
  },
};

/// How much each kind of place (except schools, which depend on the product's
/// student demand) brings customers to [type], from 0 to 1. Kinds that are
/// absent do not count for this business.
Map<TrafficKind, double> trafficWeightsFor(BusinessType type) =>
    _typeWeights[type.id] ?? _categoryWeights[type.category] ?? const {};

// ---------------------------------------------------------------------------
// Hazard rules
// ---------------------------------------------------------------------------

/// Distances in metres for one hazard kind. 0 means "no limit of this kind".
class HazardBuffer {
  const HazardBuffer(this.unsuitableWithin, this.cautionWithin);

  /// A block this close (or closer) is ruled out.
  final int unsuitableWithin;

  /// A block this close (or closer) gets a caution.
  final int cautionWithin;

  bool get isActive => unsuitableWithin > 0 || cautionWithin > 0;

  /// The widest distance that matters; used to draw the buffer on the map.
  int get reachMeters => unsuitableWithin > 0 ? unsuitableWithin : cautionWithin;
}

typedef HazardRules = Map<HazardKind, HazardBuffer>;

/// Food-handling businesses (the mockup's food, tea, carinderia, sari-sari).
const HazardRules foodHandlingHazardRules = {
  HazardKind.dump: HazardBuffer(250, 400),
  HazardKind.sewage: HazardBuffer(200, 350),
  HazardKind.chem: HazardBuffer(250, 400),
  HazardKind.flood: HazardBuffer(200, 350),
};

/// Pharmacies and clinics (the mockup's pharmacy).
const HazardRules healthHazardRules = {
  HazardKind.dump: HazardBuffer(200, 350),
  HazardKind.sewage: HazardBuffer(0, 250),
  HazardKind.chem: HazardBuffer(200, 350),
  HazardKind.flood: HazardBuffer(200, 350),
};

/// General shops and services (the mockup's laundry).
const HazardRules generalHazardRules = {
  HazardKind.dump: HazardBuffer(0, 250),
  HazardKind.sewage: HazardBuffer(0, 250),
  HazardKind.chem: HazardBuffer(200, 350),
  HazardKind.flood: HazardBuffer(200, 350),
};

/// Robust trades that tolerate more (the mockup's hardware store).
const HazardRules robustHazardRules = {
  HazardKind.dump: HazardBuffer(0, 250),
  HazardKind.sewage: HazardBuffer(0, 0),
  HazardKind.chem: HazardBuffer(0, 250),
  HazardKind.flood: HazardBuffer(0, 300),
};

const Set<String> _foodHandlingRetail = {
  'Sari-sari store',
  'Mini grocery',
  'Market stall',
  'Water refilling',
};
const Set<String> _healthTypes = {'Pharmacy', 'Clinic', 'Diagnostic lab'};
const Set<String> _robustTypes = {
  'Hardware',
  'LPG',
  'Auto repair',
  'Motorcycle shop',
  'Car wash',
  'Vulcanizing',
  'Workshop',
  'Warehouse',
  'Logistics hub',
  'Recycling',
};

/// Safe distances for [type].
HazardRules hazardRulesFor(BusinessType type) {
  if (type.category.isFood || _foodHandlingRetail.contains(type.id)) {
    return foodHandlingHazardRules;
  }
  if (_healthTypes.contains(type.id)) return healthHazardRules;
  if (_robustTypes.contains(type.id)) return robustHazardRules;
  return generalHazardRules;
}

enum SafetyLevel {
  clear('Clear'),
  caution('Caution'),
  unsuitable('Unsuitable');

  const SafetyLevel(this.label);

  final String label;
}

/// The nearest hazard of one kind that matters for a block.
class HazardFinding {
  const HazardFinding({
    required this.kind,
    required this.meters,
    required this.limit,
    required this.severe,
  });

  final HazardKind kind;

  /// Distance from the block centre to the nearest hazard of this kind,
  /// rounded to 10 m.
  final int meters;

  /// The distance the rule asks to keep (severe) or to be careful within.
  final int limit;
  final bool severe;

  String get text => severe
      ? '${kind.label}, about $meters m away (keep $limit m or more)'
      : '${kind.label} nearby, about $meters m away';
}

class SafetyAssessment {
  const SafetyAssessment(this.level, this.findings);

  static const clear = SafetyAssessment(SafetyLevel.clear, []);

  final SafetyLevel level;

  /// Severe findings first, then cautions.
  final List<HazardFinding> findings;

  bool get isUnsuitable => level == SafetyLevel.unsuitable;
  bool get isCaution => level == SafetyLevel.caution;
  List<String> get reasons => [for (final f in findings) f.text];
}

/// Checks one block against [rules].
///
/// [nearestMeters] gives the distance in metres from the block centre to the
/// closest hazard of a kind, or `double.infinity` when there is none.
SafetyAssessment assessSafety(
  HazardRules rules,
  double Function(HazardKind kind) nearestMeters,
) {
  var level = SafetyLevel.clear;
  final severe = <HazardFinding>[];
  final warnings = <HazardFinding>[];
  for (final kind in HazardKind.values) {
    final buffer = rules[kind];
    if (buffer == null || !buffer.isActive) continue;
    final raw = nearestMeters(kind);
    if (!raw.isFinite) continue;
    final meters = (raw / 10).round() * 10;
    if (buffer.unsuitableWithin > 0 && meters <= buffer.unsuitableWithin) {
      level = SafetyLevel.unsuitable;
      severe.add(
        HazardFinding(
          kind: kind,
          meters: meters,
          limit: buffer.unsuitableWithin,
          severe: true,
        ),
      );
    } else if (meters <= buffer.cautionWithin) {
      if (level == SafetyLevel.clear) level = SafetyLevel.caution;
      warnings.add(
        HazardFinding(
          kind: kind,
          meters: meters,
          limit: buffer.cautionWithin,
          severe: false,
        ),
      );
    }
  }
  if (level == SafetyLevel.clear) return SafetyAssessment.clear;
  return SafetyAssessment(level, [...severe, ...warnings]);
}

/// Score multiplier for a block with a hazard caution.
const double cautionScoreFactor = 0.85;

// ---------------------------------------------------------------------------
// Classifying OSM infrastructure records
// ---------------------------------------------------------------------------

/// What a website infrastructure record means for the heatmap.
class InfrastructureRole {
  const InfrastructureRole.traffic(TrafficKind this.traffic) : hazard = null;
  const InfrastructureRole.hazard(HazardKind this.hazard) : traffic = null;

  final TrafficKind? traffic;
  final HazardKind? hazard;
}

Set<String> _tokens(String? tagsJson) {
  final tokens = <String>{};
  if (tagsJson == null || tagsJson.trim().isEmpty) return tokens;
  try {
    final decoded = jsonDecode(tagsJson);
    if (decoded is Map) {
      decoded.forEach((key, value) {
        final k = '$key'.toLowerCase();
        final v = '$value'.toLowerCase();
        tokens
          ..add('$k=$v')
          ..add('$k=*');
      });
    }
  } on FormatException {
    // Not JSON: fall back to keyword matching on the other fields.
  }
  return tokens;
}

bool _has(Set<String> tokens, Iterable<String> any) =>
    any.any(tokens.contains);

/// True when [text] contains any of [words] at the start of a word, so "mall"
/// does not match "small".
bool _mentions(String text, Iterable<String> words) => words.any(
  (word) => RegExp('\\b${RegExp.escape(word)}').hasMatch(text),
);

/// Like [_mentions] but the word must also end there ("park", not "parking").
bool _mentionsExact(String text, Iterable<String> words) => words.any(
  (word) => RegExp('\\b${RegExp.escape(word)}\\b').hasMatch(text),
);

/// Decides whether an OSM record is a hazard, a foot-traffic source or
/// neither. Schools return null because the school layer already covers them.
///
/// The website's category names are not documented, so this reads the OSM tags
/// first and falls back to the amenity, subcategory and name text.
InfrastructureRole? classifyInfrastructure({
  required String amenity,
  required String category,
  required String subcategory,
  String? name,
  String? tags,
}) {
  final t = _tokens(tags);
  // OSM values use underscores ("place_of_worship"); match them as words.
  final label = '${amenity.toLowerCase()} ${subcategory.toLowerCase()} '
          '${category.toLowerCase()}'
      .replaceAll('_', ' ');
  final title = (name ?? '').toLowerCase();
  final text = '$label $title';

  // Hazards first, so a "chemical plant" is not counted as a factory.
  if (_has(t, ['landuse=landfill', 'amenity=waste_disposal']) ||
      _has(t, ['amenity=waste_transfer_station']) ||
      _mentions(text, ['dumpsite', 'dump site', 'landfill'])) {
    return const InfrastructureRole.hazard(HazardKind.dump);
  }
  if (_has(t, ['man_made=wastewater_plant', 'man_made=sewage_works']) ||
      _mentions(text, [
        'sewage',
        'wastewater',
        'septic',
        'cesspool',
        'sewer',
        'creek',
        'estero',
      ])) {
    return const InfrastructureRole.hazard(HazardKind.sewage);
  }
  if (_has(t, ['industrial=chemical', 'industrial=oil', 'industrial=gas']) ||
      _has(t, ['man_made=storage_tank', 'man_made=petroleum_well']) ||
      _mentions(text, ['chemical', 'refinery', 'petrochem', 'fuel depot'])) {
    return const InfrastructureRole.hazard(HazardKind.chem);
  }
  if (_has(t, ['hazard=flood', 'flood_prone=yes', 'natural=wetland']) ||
      _mentions(text, ['flood'])) {
    return const InfrastructureRole.hazard(HazardKind.flood);
  }

  if (_has(t, ['amenity=school', 'amenity=kindergarten']) ||
      _has(t, ['amenity=college', 'amenity=university']) ||
      _mentions(label, ['school', 'kindergarten'])) {
    return null;
  }
  // Pharmacies are shops that compete with each other, not a reason to visit.
  if (_has(t, ['amenity=pharmacy']) || _mentionsExact(label, ['pharmacy'])) {
    return null;
  }
  if (_has(t, ['shop=mall', 'shop=supermarket', 'shop=department_store']) ||
      _mentions(text, ['mall', 'supermarket'])) {
    return const InfrastructureRole.traffic(TrafficKind.mall);
  }
  if (_has(t, ['amenity=marketplace']) ||
      _mentions(text, ['marketplace', 'palengke', 'public market'])) {
    return const InfrastructureRole.traffic(TrafficKind.market);
  }
  if (_has(t, ['amenity=hospital', 'amenity=clinic', 'amenity=doctors']) ||
      _has(t, ['amenity=dentist', 'amenity=health_post', 'healthcare=*']) ||
      _mentions(label, ['hospital', 'clinic', 'health'])) {
    return const InfrastructureRole.traffic(TrafficKind.health);
  }
  if (_has(t, ['amenity=place_of_worship']) ||
      _mentions(label, ['worship', 'church', 'chapel', 'mosque'])) {
    return const InfrastructureRole.traffic(TrafficKind.church);
  }
  if (_has(t, ['amenity=bus_station', 'amenity=ferry_terminal']) ||
      _has(t, ['public_transport=station', 'railway=station']) ||
      _mentions(label, ['bus station', 'terminal', 'transport'])) {
    return const InfrastructureRole.traffic(TrafficKind.terminal);
  }
  if (_has(t, ['amenity=townhall', 'amenity=police', 'amenity=fire_station']) ||
      _has(t, ['amenity=courthouse', 'amenity=post_office', 'office=government']) ||
      _has(t, ['building=government', 'building=civic']) ||
      _mentions(label, ['government', 'townhall', 'police', 'fire station'])) {
    return const InfrastructureRole.traffic(TrafficKind.govt);
  }
  if (_has(t, ['leisure=park', 'leisure=garden', 'leisure=playground']) ||
      _mentionsExact(label, ['park', 'plaza', 'garden', 'playground'])) {
    return const InfrastructureRole.traffic(TrafficKind.park);
  }
  if (_has(t, ['landuse=construction', 'building=construction']) ||
      _has(t, ['construction=*']) ||
      _mentions(text, ['construction'])) {
    return const InfrastructureRole.traffic(TrafficKind.construction);
  }
  if (_has(t, ['building=industrial', 'landuse=industrial']) ||
      _has(t, ['man_made=works', 'industrial=*']) ||
      _mentions(label, ['industrial', 'factory'])) {
    return const InfrastructureRole.traffic(TrafficKind.factory);
  }
  if (_has(t, ['building=office', 'amenity=bank', 'amenity=coworking_space']) ||
      _has(t, ['office=*']) ||
      _mentions(label, ['office', 'bank'])) {
    return const InfrastructureRole.traffic(TrafficKind.office);
  }
  if (_has(t, ['building=apartments', 'building=dormitory']) ||
      _has(t, ['building=residential', 'landuse=residential']) ||
      _mentions(text, ['subdivision', 'residences', 'apartment', 'dormitory'])) {
    return const InfrastructureRole.traffic(TrafficKind.home);
  }
  return null;
}
