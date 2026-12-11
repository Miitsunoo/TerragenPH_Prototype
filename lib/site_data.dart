import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';

import 'business_types.dart' show spaceTypesOf;
import 'firebase_options.dart';
import 'site_context.dart';

class CityData {
  const CityData({
    required this.projection,
    required this.barangays,
    required this.schools,
    required this.businesses,
    required this.infrastructure,
    required this.lots,
    required this.scoringSettings,
    this.trafficSources = const [],
  });

  final MapProjection projection;
  final List<Barangay> barangays;
  final List<CityPoint> schools;
  final List<FoodBusiness> businesses;
  final List<InfrastructureFeature> infrastructure;
  final List<CommercialLot> lots;
  final MobileScoringSettings scoringSettings;

  /// Other establishments that bring customers (markets, factories, churches,
  /// terminals, ...). Schools are in [schools], not here.
  final List<TrafficSource> trafficSources;

  static Future<CityData> load() async {
    final bundled = await loadBundled();
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
    final snapshot = await FirebaseFirestore.instance
        .collection('publicData')
        .doc('mobileBootstrap')
        .get();
    if (!snapshot.exists) {
      throw StateError(
        'The website has not synced data to Firebase yet. '
        'Sign in to the website admin portal and sync mobile data.',
      );
    }
    final payload = snapshot.data()?['payload'];
    if (payload is! String) {
      throw const FormatException(
        'Firebase mobile data has an invalid payload.',
      );
    }
    final decoded = jsonDecode(payload);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
        'Firebase mobile data must be a JSON object.',
      );
    }
    final osm = await loadOsmInfrastructure();
    return bundled.withRemoteData(withOsmInfrastructure(decoded, osm));
  }

  /// Named places exported from OpenStreetMap (Overpass Turbo) for
  /// Valenzuela City, in the website's infrastructure record format. They fill
  /// in kinds the website's import leaves out (factories, offices, housing,
  /// construction sites). Data (c) OpenStreetMap contributors, ODbL.
  static Future<List<Map<String, dynamic>>> loadOsmInfrastructure() async {
    try {
      final json = jsonDecode(
        await rootBundle.loadString('assets/osm_infrastructure.json'),
      );
      if (json is Map<String, dynamic>) {
        return _optionalList(json['infrastructure']);
      }
    } catch (_) {
      // Asset missing from this build or unreadable: use the website data
      // alone.
    }
    return const [];
  }

  /// [data] (the website snapshot) with the [osm] records added to its
  /// `infrastructure` list. A website record wins over the OSM record with the
  /// same OSM type and ID, so website edits are never overwritten.
  static Map<String, dynamic> withOsmInfrastructure(
    Map<String, dynamic> data,
    List<Map<String, dynamic>> osm,
  ) {
    if (osm.isEmpty) return data;
    final website = _optionalList(data['infrastructure']);
    // "node"/"n", "way"/"w" and "relation"/"r" are the same OSM type.
    String key(Map<String, dynamic> item) {
      final type = '${item['osmType'] ?? ''}'.trim().toLowerCase();
      return '${type.isEmpty ? '?' : type[0]}/${item['osmId']}';
    }
    final seen = {for (final item in website) key(item)};
    return {
      ...data,
      'infrastructure': [
        ...website,
        for (final item in osm)
          if (!seen.contains(key(item))) item,
      ],
    };
  }

  static Future<CityData> loadBundled() async {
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
      infrastructure: const [],
      lots: (json['lots'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map((item) => CommercialLot.fromJson(item, projection))
          .toList(),
      scoringSettings: const MobileScoringSettings.defaults(),
      trafficSources: _optionalList(json['trafficSources'])
          .map((item) => TrafficSource.fromJson(item, projection))
          .whereType<TrafficSource>()
          .toList(),
    );
  }

  /// The first non-empty text among [keys], or '' when the website record has
  /// none of them. These fields are optional, so a missing one is not an error.
  static String _firstText(Map<String, dynamic> item, List<String> keys) {
    for (final key in keys) {
      final value = item[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return '';
  }

  static List<Map<String, dynamic>> _optionalList(Object? value) =>
      value is List<dynamic> ? value.cast<Map<String, dynamic>>() : const [];

  CityData withRemoteData(Map<String, dynamic> data) {
    final map = _asMap(data['map'], 'map');
    final centers = <int, _RemoteBarangayCenter>{};
    final barangayIdsByCell = <String, int>{};
    for (final value in _asList(map['barangays'], 'map.barangays')) {
      final item = _asMap(value, 'map.barangays[]');
      final id = _asInt(item['id'], 'barangay.id');
      if (centers.containsKey(id)) {
        throw FormatException('Duplicate barangay ID in website data: $id');
      }
      final remoteName = _asString(item['name'], 'barangay.name');
      final local = _findBarangay(remoteName);
      if (local == null) {
        throw FormatException('Unknown barangay in website data: $remoteName');
      }
      centers[id] = _RemoteBarangayCenter(
        name: local.name,
        x: _asDouble(item['centerX'], 'barangay.centerX'),
        y: _asDouble(item['centerY'], 'barangay.centerY'),
        location: local.centroid,
      );
    }
    if (centers.length != barangays.length ||
        centers.values.map((center) => center.name).toSet().length !=
            barangays.length) {
      throw FormatException(
        'Expected ${barangays.length} barangays from the website; '
        'received ${centers.length}.',
      );
    }
    for (final value in _asList(map['gridCells'], 'map.gridCells')) {
      final item = _asMap(value, 'map.gridCells[]');
      final x = _asInt(item['x'], 'gridCell.x');
      final y = _asInt(item['y'], 'gridCell.y');
      final barangayId = _asInt(item['barangayId'], 'gridCell.barangayId');
      if (!centers.containsKey(barangayId)) {
        throw FormatException('Grid cell references an unknown barangay ID.');
      }
      barangayIdsByCell['$x-$y'] = barangayId;
    }

    CityPoint makePoint(Map<String, dynamic> item, String path) {
      final x = _asDouble(item['x'], '$path.x');
      final y = _asDouble(item['y'], '$path.y');
      final rawBarangayId = item['barangayId'];
      final barangayId = rawBarangayId is num
          ? rawBarangayId.toInt()
          : barangayIdsByCell['${x.floor()}-${y.floor()}'];
      final center = barangayId == null ? null : centers[barangayId];
      if (center == null) {
        throw FormatException(
          '$path does not map to a known website barangay or grid cell.',
        );
      }
      final location =
          center.location +
          Offset(
            (x - center.x) * 250 * projection.scale,
            (y - center.y) * 250 * projection.scale,
          );
      return CityPoint(
        id: _asInt(item['id'], '$path.id').toString(),
        name: _asString(item['name'], '$path.name'),
        barangay: center.name,
        location: location,
        cellX: location.dx / gridCellSize,
        cellY: location.dy / gridCellSize,
      );
    }

    final rawSchools = _asList(
      data['schools'],
      'schools',
    ).map((item) => makePoint(_asMap(item, 'schools[]'), 'schools[]')).toList();
    final remoteBusinesses = _asList(data['foodStores'], 'foodStores').map((
      value,
    ) {
      final item = _asMap(value, 'foodStores[]');
      final point = makePoint(item, 'foodStores[]');
      final lat = item['latitude'];
      final lng = item['longitude'];
      final location = lat is num && lng is num
          ? projection.project(lat.toDouble(), lng.toDouble()) : point.location;
      return FoodBusiness(
        id: point.id,
        name: point.name,
        barangay: point.barangay,
        location: location,
        cellX: location.dx / gridCellSize,
        cellY: location.dy / gridCellSize,
        type: (item['businessType']?.toString().trim().isNotEmpty ?? false)
            ? item['businessType'].toString().trim() : 'Food store',
        itemsSold: item['itemsSold']?.toString() ?? '',
      );
    }).toList();
    final remoteInfrastructure =
        (data['infrastructure'] == null
                ? const <dynamic>[]
                : _asList(data['infrastructure'], 'infrastructure'))
            .map(
              (value) => InfrastructureFeature.fromJson(
                _asMap(value, 'infrastructure[]'),
              ),
            )
            .toList();
    // Website schools sometimes carry placeholder names ("School 8") and the
    // same school more than once. A placeholder takes the name of the closest
    // named OSM school; one with no named school nearby is dropped, and
    // repeats of the same school are kept only once.
    final namedOsmSchools = [
      for (final feature in remoteInfrastructure)
        if (!isPlaceholderName(feature.name) &&
            isSchoolInfrastructure(
              amenity: feature.amenity,
              category: feature.category,
              subcategory: feature.subcategory,
              tags: feature.tags,
            ))
          (
            name: feature.name!.trim(),
            location: projection.project(feature.latitude, feature.longitude),
          ),
    ];
    final remoteSchools = _namedSchools(rawSchools, namedOsmSchools);

    final allRemoteLots = _asList(data['listings'], 'listings').map((value) {
      final item = _asMap(value, 'listings[]');
      final base = makePoint({...item, 'name': item['type']}, 'listings[]');
      final features = _asList(item['features'], 'listings[].features')
          .map((feature) => _asString(feature, 'listings[].features[]'))
          .toList();
      final photo = _firstText(item, ['photoUrl', 'imageUrl', 'photo']);
      // Website records often have no owner contact yet, so the prototype fills
      // in made-up details (the same ones every time for the same listing).
      final dummy = dummyOwnerFor(base.id);
      final ownerText = _firstText(item, ['businessName', 'ownerName']);
      final owner = ownerText.isEmpty ? dummy.name : ownerText;
      final contact = _firstText(item, ['contact', 'contactNumber', 'phone']);
      final email = _firstText(item, ['email', 'contactEmail', 'ownerEmail']);
      final socials = item['socials'] is Map
          ? {
              for (final e in (item['socials'] as Map).entries)
                '${e.key}': '${e.value}',
            }
          : <String, String>{};
      final photos = item['photos'] is List
          ? [for (final p in item['photos'] as List) '$p']
          : item['images'] is List
          ? [for (final p in item['images'] as List) '$p']
          : [if (photo.isNotEmpty) photo];
      return CommercialLot(
        id: base.id,
        name: base.name,
        barangay: base.barangay,
        location: base.location,
        cellX: base.cellX,
        cellY: base.cellY,
        type: _asString(item['type'], 'listings[].type'),
        areaSqm: _asDouble(item['areaSqm'], 'listings[].areaSqm').round(),
        rentPerMonth: _asDouble(
          item['monthlyRent'],
          'listings[].monthlyRent',
        ).round(),
        owner: owner,
        features: features,
        contact: contact.isEmpty ? dummy.contact : contact,
        email: email.isEmpty ? dummy.email : email,
        socials: socials.isEmpty ? dummy.socials : socials,
        address: _firstText(item, ['address', 'streetAddress', 'location']),
        description: _firstText(item, ['description', 'details']),
        photos: photos,
        isSample: contact.isEmpty || email.isEmpty || socials.isEmpty,
      );
    }).toList();
    // The prototype lists only the three [spaceTypeOptions] kinds of space.
    final remoteLots = listedKindsOnly
        ? allRemoteLots.where((lot) => lot.spaceTypes.isNotEmpty).toList()
        : allRemoteLots;

    // Website infrastructure records feed customer generating infrastructure.
    // Only real, named website places are used; the bundled sample points
    // ("Sample factory 3") are dropped, even for kinds the website has none of.
    final remoteTraffic = <TrafficSource>[];
    for (final feature in remoteInfrastructure) {
      final role = classifyInfrastructure(
        amenity: feature.amenity,
        category: feature.category,
        subcategory: feature.subcategory,
        name: feature.name,
        tags: feature.tags,
      );
      if (role == null) continue;
      // Unnamed records ("school", "clinic") cannot be told apart in a list.
      final featureName = feature.name?.trim() ?? '';
      if (isPlaceholderName(featureName) ||
          normalizePlaceName(featureName) ==
              normalizePlaceName(feature.subcategory) ||
          normalizePlaceName(featureName) ==
              normalizePlaceName(feature.amenity)) {
        continue;
      }
      final location = projection.project(feature.latitude, feature.longitude);
      final point = (
        id: 'OSM-${feature.osmType}-${feature.osmId}',
        name: featureName,
        barangay: barangayAt(location) ?? '',
        location: location,
      );
      remoteTraffic.add(
        TrafficSource(
          id: point.id,
          name: point.name,
          barangay: point.barangay,
          location: point.location,
          cellX: point.location.dx / gridCellSize,
          cellY: point.location.dy / gridCellSize,
          kind: role.traffic,
        ),
      );
    }
    // OSM often maps one place twice (as a point and as a building outline).
    final uniqueTraffic = _withoutRepeats(
      remoteTraffic,
      sameKind: (a, b) => a.kind == b.kind,
    );

    return CityData(
      projection: projection,
      barangays: barangays,
      schools: remoteSchools,
      businesses: remoteBusinesses,
      infrastructure: remoteInfrastructure,
      lots: remoteLots,
      trafficSources: uniqueTraffic,
      scoringSettings: MobileScoringSettings.fromRemote(
        _asMap(
          _asMap(data['scoring'], 'scoring')['spatial'],
          'scoring.spatial',
        ),
      ),
    );
  }

  /// Places with the same name closer than this are one place listed twice.
  static const double _repeatMeters = 120;

  /// How far a placeholder school may be from the named OSM school whose
  /// name it takes. Website points snap to a grid, so this allows some slack.
  static const double _schoolMatchMeters = 300;

  static double _metersApart(Offset a, Offset b) =>
      (a - b).distance / gridCellSize * metersPerCell;

  /// Keeps the first of each group of [points] that share a name and sit
  /// within [_repeatMeters] of each other.
  static List<T> _withoutRepeats<T extends CityPoint>(
    List<T> points, {
    bool Function(T a, T b)? sameKind,
  }) {
    final kept = <T>[];
    for (final point in points) {
      final key = normalizePlaceName(point.name);
      final repeat = kept.any(
        (other) =>
            normalizePlaceName(other.name) == key &&
            (sameKind?.call(point, other) ?? true) &&
            _metersApart(point.location, other.location) <= _repeatMeters,
      );
      if (!repeat) kept.add(point);
    }
    return kept;
  }

  /// Website schools with real names only, each school once.
  static List<CityPoint> _namedSchools(
    List<CityPoint> rawSchools,
    List<({String name, Offset location})> namedOsmSchools,
  ) {
    // Collapse repeats first so copies of one school do not each grab a
    // different nearby name.
    final schools = _withoutRepeats(rawSchools);
    final usedNames = {
      for (final school in schools)
        if (!isPlaceholderName(school.name)) normalizePlaceName(school.name),
    };
    final named = <CityPoint>[];
    for (final school in schools) {
      if (!isPlaceholderName(school.name)) {
        named.add(school);
        continue;
      }
      ({String name, Offset location})? match;
      var best = _schoolMatchMeters;
      for (final osm in namedOsmSchools) {
        if (usedNames.contains(normalizePlaceName(osm.name))) continue;
        final meters = _metersApart(school.location, osm.location);
        if (meters <= best) {
          best = meters;
          match = osm;
        }
      }
      if (match == null) continue; // No real name for it: drop it.
      usedNames.add(normalizePlaceName(match.name));
      named.add(
        CityPoint(
          id: school.id,
          name: match.name,
          barangay: school.barangay,
          location: school.location,
          cellX: school.cellX,
          cellY: school.cellY,
        ),
      );
    }
    return _withoutRepeats(named);
  }

  Barangay? _findBarangay(String remoteName) {
    final normalized = _normalizeBarangay(remoteName);
    for (final barangay in barangays) {
      if (_normalizeBarangay(barangay.name) == normalized) {
        return barangay;
      }
    }
    final aliases = <String, String>{
      'hentdeleon': 'gentdeleon',
      'vientereales': 'veintereales',
      'polo': 'pulo',
    };
    final canonical = aliases[normalized] ?? normalized;
    for (final barangay in barangays) {
      final local = _normalizeBarangay(barangay.name);
      if ((aliases[local] ?? local) == canonical) {
        return barangay;
      }
    }
    return null;
  }

  String _normalizeBarangay(String value) =>
      value.toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '');

  String? barangayAt(Offset point) {
    for (final barangay in barangays) {
      if (barangay.rings.any((ring) => pointInRing(point, ring))) {
        return barangay.name;
      }
    }
    return null;
  }
}

class InfrastructureFeature {
  const InfrastructureFeature({
    required this.id,
    required this.osmType,
    required this.osmId,
    required this.name,
    required this.amenity,
    required this.category,
    required this.subcategory,
    required this.latitude,
    required this.longitude,
    required this.tags,
    required this.gridX,
    required this.gridY,
    required this.barangayId,
    required this.blockId,
    required this.gridVersion,
    required this.mappedAt,
    required this.importedAt,
  });

  final String id;
  final String osmType;
  final String osmId;
  final String? name;
  final String amenity;
  final String category;
  final String subcategory;
  final double latitude;
  final double longitude;
  final String? tags;
  final double? gridX;
  final double? gridY;
  final int? barangayId;
  final int? blockId;
  final String? gridVersion;
  final String? mappedAt;
  final String? importedAt;

  factory InfrastructureFeature.fromJson(
    Map<String, dynamic> json,
  ) => InfrastructureFeature(
    id: _asString(json['id'], 'infrastructure.id'),
    osmType: _asString(json['osmType'], 'infrastructure.osmType'),
    osmId: _asString(json['osmId'], 'infrastructure.osmId'),
    name: _asNullableString(json['name'], 'infrastructure.name'),
    amenity: _asString(json['amenity'], 'infrastructure.amenity'),
    category: _asString(json['category'], 'infrastructure.category'),
    subcategory: _asString(json['subcategory'], 'infrastructure.subcategory'),
    latitude: _asDouble(json['latitude'], 'infrastructure.latitude'),
    longitude: _asDouble(json['longitude'], 'infrastructure.longitude'),
    tags: _asNullableString(json['tags'], 'infrastructure.tags'),
    gridX: _asNullableDouble(json['gridX'], 'infrastructure.gridX'),
    gridY: _asNullableDouble(json['gridY'], 'infrastructure.gridY'),
    barangayId: _asNullableInt(json['barangayId'], 'infrastructure.barangayId'),
    blockId: _asNullableInt(json['blockId'], 'infrastructure.blockId'),
    gridVersion: _asNullableString(
      json['gridVersion'],
      'infrastructure.gridVersion',
    ),
    mappedAt: _asNullableString(json['mappedAt'], 'infrastructure.mappedAt'),
    importedAt: _asNullableString(
      json['importedAt'],
      'infrastructure.importedAt',
    ),
  );
}

class MobileScoringSettings {
  const MobileScoringSettings({
    required this.mode,
    required this.customWeights,
    required this.schoolReachMeters,
    required this.competitionReachFactor,
    required this.lotReachMeters,
  });

  const MobileScoringSettings.defaults()
    : mode = 'entropy',
      customWeights = const [40, 30, 30],
      schoolReachMeters = 500,
      competitionReachFactor = 0.9,
      lotReachMeters = 400;

  final String mode;
  final List<int> customWeights;
  final double schoolReachMeters;
  final double competitionReachFactor;
  final double lotReachMeters;

  factory MobileScoringSettings.fromRemote(Map<String, dynamic> json) {
    final custom = _asList(json['custom'], 'scoring.spatial.custom');
    if (custom.length != 3) {
      throw const FormatException(
        'Website scoring settings must have three custom weights.',
      );
    }
    return MobileScoringSettings(
      mode: _asString(json['mode'], 'scoring.spatial.mode'),
      customWeights: custom
          .map((value) => _asDouble(value, 'scoring.spatial.custom[]').round())
          .toList(),
      schoolReachMeters: _asDouble(json['radius'], 'scoring.spatial.radius'),
      competitionReachFactor: _asDouble(
        json['compFactor'],
        'scoring.spatial.compFactor',
      ),
      lotReachMeters: _asDouble(json['lotReach'], 'scoring.spatial.lotReach'),
    );
  }
}

class _RemoteBarangayCenter {
  const _RemoteBarangayCenter({
    required this.name,
    required this.x,
    required this.y,
    required this.location,
  });

  final String name;
  final double x;
  final double y;
  final Offset location;
}

Map<String, dynamic> _asMap(Object? value, String path) {
  if (value is Map<String, dynamic>) return value;
  throw FormatException('$path must be an object.');
}

List<dynamic> _asList(Object? value, String path) {
  if (value is List<dynamic>) return value;
  throw FormatException('$path must be a list.');
}

String _asString(Object? value, String path) {
  if (value is String) return value;
  throw FormatException('$path must be a string.');
}

int _asInt(Object? value, String path) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  throw FormatException('$path must be a number.');
}

double _asDouble(Object? value, String path) {
  if (value is num) return value.toDouble();
  throw FormatException('$path must be a number.');
}

String? _asNullableString(Object? value, String path) {
  if (value == null || value is String) return value as String?;
  throw FormatException('$path must be a string or null.');
}

double? _asNullableDouble(Object? value, String path) {
  if (value == null || value is num) return (value as num?)?.toDouble();
  throw FormatException('$path must be a number or null.');
}

int? _asNullableInt(Object? value, String path) {
  if (value == null || value is num) return (value as num?)?.toInt();
  throw FormatException('$path must be a number or null.');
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

  ({double latitude, double longitude}) unproject(Offset point) {
    final xMeters = (point.dx - offsetX) / scale + originX;
    final yMeters = (point.dy - offsetY) / scale + originY;
    final longitude =
        xMeters / (111320 * math.cos(latitudeOrigin * math.pi / 180)) +
        longitudeOrigin;
    final latitude = latitudeOrigin - yMeters / 110574;
    return (latitude: latitude, longitude: longitude);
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

  Offset get centroid {
    var weightedX = 0.0;
    var weightedY = 0.0;
    var totalArea = 0.0;
    for (final ring in rings) {
      if (ring.length < 3) continue;
      var twiceArea = 0.0;
      var centerX = 0.0;
      var centerY = 0.0;
      for (var i = 0; i < ring.length; i++) {
        final current = ring[i];
        final next = ring[(i + 1) % ring.length];
        final cross = current.dx * next.dy - next.dx * current.dy;
        twiceArea += cross;
        centerX += (current.dx + next.dx) * cross;
        centerY += (current.dy + next.dy) * cross;
      }
      if (twiceArea == 0) continue;
      final area = twiceArea.abs() / 2;
      weightedX += centerX / (3 * twiceArea) * area;
      weightedY += centerY / (3 * twiceArea) * area;
      totalArea += area;
    }
    return totalArea == 0
        ? label
        : Offset(weightedX / totalArea, weightedY / totalArea);
  }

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
    this.itemsSold = '',
  });

  final String type;
  final String itemsSold;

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
      itemsSold: json['itemsSold']?.toString() ?? '',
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
    this.features = const [],
    this.contact = '',
    this.email = '',
    this.socials = const {},
    this.address = '',
    this.description = '',
    this.details = const {},
    this.photos = const [],
    this.isSample = false,
  });

  final String type;
  final int areaSqm;
  final int rentPerMonth;
  /// Name of the owner.
  final String owner;

  /// What the space has (street frontage, roll-up shutter, utilities, ...).
  final List<String> features;

  /// The features as one line.
  String get feature => features.join(', ');

  /// Which of the three [spaceTypeOptions] kinds of space this is.
  Set<String> get spaceTypes =>
      spaceTypesOf(type, details['Property type'] ?? '');

  /// Owner's contact number. Empty when the listing has none, in which case
  /// the app offers an inquiry message instead.
  final String contact;

  /// Owner's email. Empty when the listing has none.
  final String email;

  /// Owner's social media, platform to handle or link (for example
  /// `Facebook: facebook.com/...`). Empty when the owner has none.
  final Map<String, String> socials;

  /// The exact street address of the space.
  final String address;

  /// A short description of the space.
  final String description;

  /// Lease details such as lease term, advance and deposit, availability.
  final Map<String, String> details;

  /// Pictures of the space: asset paths (`assets/...`) or web links. The app
  /// draws a placeholder when there are none.
  final List<String> photos;

  /// True for the made-up records bundled with the prototype.
  final bool isSample;

  /// Whether this is a storefront (a ground-floor unit or shop-house).
  bool get isStorefront => storefrontLotTypes.contains(type);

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
      features: json['features'] is List
          ? [for (final f in json['features'] as List) '$f']
          : [if (json['feature'] is String) json['feature'] as String],
      contact: json['contact'] as String? ?? '',
      email: json['email'] as String? ?? '',
      socials: json['socials'] is Map
          ? {
              for (final e in (json['socials'] as Map).entries)
                '${e.key}': '${e.value}',
            }
          : const {},
      address: json['address'] as String? ?? '',
      description: json['description'] as String? ?? '',
      details: json['details'] is Map
          ? {
              for (final e in (json['details'] as Map).entries)
                '${e.key}': '${e.value}',
            }
          : const {},
      photos: json['photos'] is List
          ? [for (final p in json['photos'] as List) '$p']
          : const [],
      isSample: json['sample'] as bool? ?? false,
    );
  }
}

/// The prototype lists only storefronts & commercial stalls, warehouses &
/// industrial spaces, and lot-only & real estate leases/sales. Set to false to
/// also list any other kind of space the website may supply.
const bool listedKindsOnly = true;

/// Lot types that count as a storefront.
const Set<String> storefrontLotTypes = {
  'Storefront',
  'Ground-floor unit',
  'Shop-house',
};

/// An establishment that brings customers to nearby businesses.
class TrafficSource extends CityPoint {
  const TrafficSource({
    required super.id,
    required super.name,
    required super.barangay,
    required super.location,
    required super.cellX,
    required super.cellY,
    required this.kind,
  });

  final TrafficKind kind;

  /// Null when the record's `kind` is missing or unknown, so one bad record
  /// does not stop the app from loading.
  static TrafficSource? fromJson(
    Map<String, dynamic> json,
    MapProjection projection,
  ) {
    final kind = _kindByName(TrafficKind.values, json['kind']);
    if (kind == null || kind == TrafficKind.school) return null;
    final point = CityPoint.fromJson(json, projection);
    return TrafficSource(
      id: point.id,
      name: point.name,
      barangay: point.barangay,
      location: point.location,
      cellX: point.cellX,
      cellY: point.cellY,
      kind: kind,
    );
  }
}

T? _kindByName<T extends Enum>(List<T> values, Object? name) {
  for (final value in values) {
    if (value.name == name) return value;
  }
  return null;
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
const double metersPerCell = 510;

/// Made-up owner details for listings that arrive without any.
class DummyOwner {
  const DummyOwner({
    required this.name,
    required this.email,
    required this.contact,
    required this.socials,
  });

  final String name;
  final String email;
  final String contact;
  final Map<String, String> socials;
}

const _dummyFirstNames = [
  'Maria', 'Jose', 'Ana', 'Ramon', 'Liza', 'Carlo', 'Rosa', 'Eduardo',
];
const _dummyLastNames = [
  'Reyes', 'Santos', 'Cruz', 'Dela Cruz', 'Garcia', 'Mendoza', 'Bautista',
  'Villanueva',
];

/// The same made-up owner for the same listing [id], every time.
DummyOwner dummyOwnerFor(String id) {
  var hash = 17;
  for (final unit in id.codeUnits) {
    hash = (hash * 31 + unit) & 0x7fffffff;
  }
  final first = _dummyFirstNames[hash % _dummyFirstNames.length];
  final last = _dummyLastNames[(hash ~/ 8) % _dummyLastNames.length];
  final handle = 'sample.${first.toLowerCase()}${last.toLowerCase().replaceAll(' ', '')}';
  final digits = (hash % 9000 + 1000).toString();
  final number = '0917 555 $digits';
  return DummyOwner(
    name: '$first $last',
    email: '$handle@example.com',
    contact: number,
    socials: {
      'Facebook': 'facebook.com/$handle',
      if (hash.isEven) 'Instagram': '@$handle',
    },
  );
}
