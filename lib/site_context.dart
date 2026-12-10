/// Rules and weights for customer generating infrastructure.
///
/// This file has no Flutter imports so the scoring rules can be tested on their
/// own. The weights are prototype assumptions carried over from the mockup.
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

/// Weights for the business types the mockup models explicitly (its
/// carinderia is the Eatery type and its milk tea shop is the Café type).
const Map<String, _W> _typeWeights = {
  'Eatery': {
    TrafficKind.factory: 1.0,
    TrafficKind.market: 0.8,
    TrafficKind.office: 0.6,
    TrafficKind.terminal: 0.5,
    TrafficKind.construction: 0.5,
    TrafficKind.govt: 0.3,
  },
  'Cafe': {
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
// Classifying OSM infrastructure records
// ---------------------------------------------------------------------------

/// What a website infrastructure record means for the heatmap.
class InfrastructureRole {
  const InfrastructureRole.traffic(this.traffic);

  final TrafficKind traffic;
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

/// Decides whether an OSM record is a customer source or neither. Schools
/// return null because the school layer already covers them.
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

// ---------------------------------------------------------------------------
// Place names
// ---------------------------------------------------------------------------

/// Words that describe what a place is rather than which place it is.
const _genericNameWords = {
  'school', 'schools', 'elementary', 'primary', 'secondary', 'high', 'senior',
  'junior', 'national', 'integrated', 'public', 'private', 'college',
  'university', 'kindergarten', 'daycare', 'day', 'care', 'center', 'centre',
  'academy', 'institute', 'learning', 'the', 'of', 'and', 'sample', 'place',
  'building', 'poi', 'point', 'location', 'site', 'market', 'church', 'chapel',
  'clinic', 'hospital', 'health', 'terminal', 'station', 'office', 'mall',
  'supermarket', 'park', 'plaza', 'government', 'factory', 'housing',
  'cluster', 'construction', 'facility', 'worship', 'amenity', 'shop',
  'store', 'no', 'name', 'unnamed', 'unknown', 'untitled', 'none', 'null',
  'n', 'a', 'na',
};

/// True when [name] is missing or is only a placeholder such as "School 8",
/// "school" or "Unnamed", so it cannot tell the user which place it is.
///
/// Descriptive names made only of generic words ("Public Market") are kept
/// unless they also carry a number, because many real places are called that.
bool isPlaceholderName(String? name) {
  if (name == null) return true;
  final text = name
      .toLowerCase()
      .replaceAll(RegExp(r'\(sample\)'), '')
      .replaceAll('_', ' ')
      .trim();
  final words = text
      .split(RegExp(r'[^a-z0-9]+'))
      .where((w) => w.isNotEmpty)
      .toList();
  if (words.isEmpty) return true;
  final allGeneric = words.every(
    (w) => _genericNameWords.contains(w) || RegExp(r'^\d+$').hasMatch(w),
  );
  if (!allGeneric) return false;
  final hasNumber = words.any((w) => RegExp(r'^\d+$').hasMatch(w));
  final named = words.where((w) => !RegExp(r'^\d+$').hasMatch(w)).toList();
  const unknown = {'unnamed', 'unknown', 'untitled', 'none', 'null', 'na'};
  return hasNumber || named.length <= 1 || named.any(unknown.contains);
}

/// Lower-case letters and digits only, for comparing names.
String normalizePlaceName(String name) => name
    .toLowerCase()
    .replaceAll(RegExp(r'\(sample\)'), '')
    .replaceAll(RegExp('[^a-z0-9]'), '');

/// True when an OSM record is a school, kindergarten, college or university.
bool isSchoolInfrastructure({
  required String amenity,
  required String category,
  required String subcategory,
  String? tags,
}) {
  final t = _tokens(tags);
  final label = '${amenity.toLowerCase()} ${subcategory.toLowerCase()} '
          '${category.toLowerCase()}'
      .replaceAll('_', ' ');
  return _has(t, [
        'amenity=school',
        'amenity=kindergarten',
        'amenity=college',
        'amenity=university',
      ]) ||
      _mentions(label, ['school', 'kindergarten', 'college', 'university']);
}
