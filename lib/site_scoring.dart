import 'dart:math' as math;
import 'dart:ui';

import 'business_profile.dart';
import 'site_data.dart';

class SiteCell {
  const SiteCell({
    required this.x,
    required this.y,
    required this.zone,
    required this.raw,
    required this.factors,
    required this.score,
    required this.heat,
    required this.closeness,
    this.fit = 1.0,
    this.openHeat = 0,
    this.distanceBlocks = 0,
    this.safety = SafetyAssessment.clear,
  });

  final int x;
  final int y;
  final String zone;
  final List<double> raw;
  final List<int> factors;
  final int score;
  final double heat;
  final double closeness;

  /// 0..1 — how close this block is to the user's preferred barangay.
  /// Always 1 when no preferred location was given.
  final double fit;

  /// 0..1 — the block's heat if no preferred barangay had been chosen. Equal
  /// to [heat] when there is no preferred location. Zero for unsuitable blocks.
  final double openHeat;

  /// How close this block is to dumpsites, sewage, chemical plants and
  /// flood-prone areas, judged by the business's safe distances.
  final SafetyAssessment safety;

  /// Too close to a hazard for the business. Such blocks are drawn hatched,
  /// have no score and are left out of rankings.
  bool get isUnsuitable => safety.isUnsuitable;

  /// Straight-line distance, in grid blocks, to the preferred barangay.
  /// 0 inside it and when no preferred location was given.
  final double distanceBlocks;

  /// The block's score across the whole city, ignoring the preferred barangay.
  int get openScore => (openHeat * 100).round();

  /// Approximate distance to the preferred barangay in kilometres.
  double get distanceKm => distanceBlocks * metersPerCell / 1000;

  String get id => '$x-$y';
  String get blockName => '${String.fromCharCode(65 + x)}${y + 1}';
}

class ScoringResult {
  const ScoringResult({
    required this.cells,
    required this.weights,
    required this.entropy,
    this.focusBarangay,
    this.hazardScreening = false,
  });

  /// Whether blocks were checked against hazards. Off when the user turned
  /// safety screening off or when no business was chosen.
  final bool hazardScreening;

  final List<SiteCell> cells;
  final List<double> weights;
  final List<double> entropy;

  /// The preferred barangay the heatmap was focused on, if any.
  final String? focusBarangay;

  /// Blocks ruled out because they are too close to a hazard.
  int get unsuitableCount => cells.where((cell) => cell.isUnsuitable).length;

  /// The best block that is not ruled out. When every block is ruled out, the
  /// first block, so callers always have something to show.
  SiteCell get best {
    final ranked = rank();
    return ranked.isEmpty ? cells.first : ranked.first;
  }

  SiteCell? cell(String id) {
    for (final candidate in cells) {
      if (candidate.id == id) return candidate;
    }
    return null;
  }

  /// Best blocks inside the preferred barangay. When the barangay has no block
  /// of its own, the blocks closest to it come first instead. Empty when no
  /// preferred location was given.
  List<SiteCell> preferredPicks({int limit = 5}) {
    final focus = focusBarangay;
    if (focus == null) return const [];
    final inside = cells
        .where((cell) => cell.zone == focus && !cell.isUnsuitable)
        .toList();
    if (inside.isNotEmpty) {
      inside.sort((a, b) => b.score.compareTo(a.score));
      return inside.take(limit).toList();
    }
    return rank().take(limit).toList();
  }

  /// Other locations worth considering outside the preferred barangay.
  ///
  /// Ranked by their city-wide score ([SiteCell.openScore]) rather than the
  /// dimmed score used on the heatmap, at most one block per barangay so the
  /// options are spread out, and only blocks that score at least [minScore].
  /// Empty when no preferred location was given.
  List<SiteCell> alternatives({int limit = 5, int minScore = 40}) {
    final focus = focusBarangay;
    if (focus == null) return const [];
    final candidates = cells
        .where(
          (cell) =>
              cell.zone != focus &&
              !cell.isUnsuitable &&
              cell.openScore >= minScore,
        )
        .toList()
      ..sort((a, b) {
        final byScore = b.openScore.compareTo(a.openScore);
        return byScore != 0
            ? byScore
            : a.distanceBlocks.compareTo(b.distanceBlocks);
      });
    final seen = <String>{};
    final picks = <SiteCell>[];
    for (final cell in candidates) {
      if (!seen.add(cell.zone)) continue;
      picks.add(cell);
      if (picks.length == limit) break;
    }
    return picks;
  }

  /// Blocks from best to worst. Blocks ruled out by hazard screening are left
  /// out unless [includeUnsuitable] is set.
  List<SiteCell> rank({
    bool byLots = false,
    String barangay = '',
    bool includeUnsuitable = false,
  }) {
    final ranked = cells
        .where(
          (cell) =>
              (barangay.isEmpty || cell.zone == barangay) &&
              (includeUnsuitable || !cell.isUnsuitable),
        )
        .toList();
    ranked.sort(
      (a, b) => byLots
          ? b.factors[2].compareTo(a.factors[2])
          : b.score.compareTo(a.score),
    );
    return ranked;
  }
}

class SiteScorer {
  const SiteScorer(this.city);

  final CityData city;

  ScoringResult compute({
    required double schoolRadiusMeters,
    required bool useEntropy,
    required List<double> customWeights,
    BusinessProfile? profile,
    bool hazardScreening = true,
    Set<TrafficKind>? trafficKinds,
  }) {
    final reach = schoolRadiusMeters / metersPerCell + 0.6;
    final competitionReach =
        reach * city.scoringSettings.competitionReachFactor;
    final lotReach = 1.1 * city.scoringSettings.lotReachMeters / 400;
    final activeProfile = profile;
    final double Function(CityPoint)? competitorWeightOf = activeProfile == null
        ? null
        : (point) => activeProfile.competitorWeight(
            point is FoodBusiness ? point.type : '',
          );
    final double Function(CityPoint)? lotWeightOf = activeProfile == null
        ? null
        : (point) =>
              activeProfile.lotWeight(point is CommercialLot ? point.type : '');
    // How much each kind of place brings customers. Without a business only
    // schools count, as before. [trafficKinds] lets the user pick the kinds
    // that count; null means all of them.
    final sourceWeight = <TrafficKind, double>{
      for (final kind in TrafficKind.values)
        kind: trafficKinds != null && !trafficKinds.contains(kind)
            ? 0.0
            : activeProfile == null
            ? (kind == TrafficKind.school ? 1.0 : 0.0)
            : activeProfile.trafficWeight(kind),
    };
    final hazardsByKind = <HazardKind, List<HazardSite>>{
      for (final kind in HazardKind.values)
        kind: [
          for (final hazard in city.hazards)
            if (hazard.kind == kind) hazard,
        ],
    };
    final hazardRules = activeProfile?.hazardRules;
    final screening = hazardScreening && hazardRules != null;
    final cells = <_RawCell>[];
    for (var y = 0; y < gridRows; y++) {
      for (var x = 0; x < gridColumns; x++) {
        final center = Offset(x + 0.5, y + 0.5);
        final point = Offset(
          center.dx * gridCellSize,
          center.dy * gridCellSize,
        );
        final zone = city.barangayAt(point);
        if (zone == null) continue;

        cells.add(
          _RawCell(
            x: x,
            y: y,
            zone: zone,
            raw: [
              _influence(
                    city.schools,
                    center,
                    reach,
                    (_) => sourceWeight[TrafficKind.school]!,
                  ) +
                  _influence(
                    city.trafficSources,
                    center,
                    reach,
                    (point) => sourceWeight[(point as TrafficSource).kind]!,
                  ) +
                  0.02,
              _influence(
                    city.businesses,
                    center,
                    competitionReach,
                    competitorWeightOf,
                  ) +
                  0.02,
              _influence(city.lots, center, lotReach, lotWeightOf) + 0.02,
            ],
          ),
        );
      }
    }
    if (cells.isEmpty) {
      throw StateError('No Valenzuela grid cells were generated.');
    }

    final entropy = List<double>.filled(3, 0);
    final baseWeights = useEntropy
        ? _entropyWeights(cells, entropy)
        : _normalizedWeights(customWeights);
    final weights = baseWeights;
    final norms = List<double>.generate(
      3,
      (factor) => math.sqrt(
        cells.fold<double>(
          0,
          (sum, cell) => sum + math.pow(cell.raw[factor], 2).toDouble(),
        ),
      ),
    );
    final values = cells
        .map(
          (cell) => List<double>.generate(
            3,
            (factor) => cell.raw[factor] / norms[factor] * weights[factor],
          ),
        )
        .toList();
    final ideal = List<double>.generate(
      3,
      (factor) => factor == 1
          ? _min(_column(values, factor))
          : _max(_column(values, factor)),
    );
    final worst = List<double>.generate(
      3,
      (factor) => factor == 1
          ? _max(_column(values, factor))
          : _min(_column(values, factor)),
    );
    final closeness = List<double>.generate(cells.length, (index) {
      final toIdeal = _distance(values[index], ideal);
      final toWorst = _distance(values[index], worst);
      final total = toIdeal + toWorst;
      return total == 0 ? 0.5 : toWorst / total;
    });
    final low = _min(closeness);
    final high = _max(closeness);
    final ranges = List<double>.generate(3, (factor) {
      final column = cells.map((cell) => cell.raw[factor]).toList();
      return _max(column) - _min(column);
    });

    final baseHeat = List<double>.generate(
      cells.length,
      (index) => high == low ? 0.0 : (closeness[index] - low) / (high - low),
    );
    final safety = <SafetyAssessment>[
      for (final cell in cells)
        screening
            ? assessSafety(
                hazardRules,
                (kind) => _nearestHazardMeters(
                  hazardsByKind[kind]!,
                  Offset(cell.x + 0.5, cell.y + 0.5),
                ),
              )
            : SafetyAssessment.clear,
    ];
    final screenedHeat = _screenHeat(baseHeat, safety);
    final focus = profile != null && profile.hasLocation
        ? profile.barangay
        : null;
    final distances = focus == null
        ? List<double>.filled(cells.length, 0)
        : _focusDistances(cells, focus);
    final fits = [for (final distance in distances) _fitFor(distance)];
    final heats = focus == null
        ? screenedHeat
        : _focusHeat(screenedHeat, fits, [
            for (final cell in cells) cell.zone == focus,
          ]);

    final scoredCells = List<SiteCell>.generate(cells.length, (index) {
      final raw = cells[index].raw;
      final heat = heats[index];
      return SiteCell(
        x: cells[index].x,
        y: cells[index].y,
        zone: cells[index].zone,
        raw: raw,
        factors: List<int>.generate(
          3,
          (factor) => ranges[factor] == 0
              ? 0
              : ((raw[factor] - _min(cells.map((cell) => cell.raw[factor]))) /
                        ranges[factor] *
                        100)
                    .round(),
        ),
        score: (heat * 100).round(),
        heat: heat,
        closeness: closeness[index],
        fit: fits[index],
        openHeat: screenedHeat[index],
        distanceBlocks: distances[index],
        safety: safety[index],
      );
    });
    return ScoringResult(
      cells: scoredCells,
      weights: weights,
      entropy: entropy,
      focusBarangay: focus,
      hazardScreening: screening,
    );
  }

  /// Distance in metres from [center] (in grid blocks) to the nearest of
  /// [hazards], or infinity when there are none.
  static double _nearestHazardMeters(List<HazardSite> hazards, Offset center) {
    var nearest = double.infinity;
    for (final hazard in hazards) {
      final distance = math.sqrt(
        math.pow(hazard.cellX - center.dx, 2) +
            math.pow(hazard.cellY - center.dy, 2),
      );
      if (distance < nearest) nearest = distance;
    }
    return nearest * metersPerCell;
  }

  /// Applies hazard screening to the heat.
  ///
  /// Unsuitable blocks drop to 0, blocks with a caution keep
  /// [cautionScoreFactor] of their heat, and the rest is rescaled so the best
  /// remaining block is still 100. With no hazards nearby the heat is returned
  /// unchanged.
  static List<double> _screenHeat(
    List<double> heat,
    List<SafetyAssessment> safety,
  ) {
    if (safety.every((item) => item.level == SafetyLevel.clear)) return heat;
    final adjusted = List<double>.generate(heat.length, (i) {
      return switch (safety[i].level) {
        SafetyLevel.unsuitable => 0.0,
        SafetyLevel.caution => heat[i] * cautionScoreFactor,
        SafetyLevel.clear => heat[i],
      };
    });
    final top = _max(adjusted);
    if (top <= 0) return adjusted;
    return [for (final value in adjusted) math.min(value / top, 1.0)];
  }

  static double _influence(
    List<CityPoint> points,
    Offset center,
    double radius, [
    double Function(CityPoint point)? weightOf,
  ]) {
    return points.fold<double>(0, (sum, point) {
      final distance = math.sqrt(
        math.pow(point.cellX - center.dx, 2) +
            math.pow(point.cellY - center.dy, 2),
      );
      final weight = weightOf == null ? 1.0 : weightOf(point);
      return sum + weight * math.exp(-math.pow(distance / radius, 2));
    });
  }

  static const double _fadeBlocks = 2.5;

  /// 1 inside the preferred barangay, fading with distance (in grid blocks).
  static double _fitFor(double distanceBlocks) =>
      math.exp(-math.pow(distanceBlocks / _fadeBlocks, 2)).toDouble();

  /// Distance in grid blocks from each cell to the preferred barangay.
  /// Barangays too small to contain a block centre are anchored at their label.
  List<double> _focusDistances(List<_RawCell> cells, String barangayName) {
    final anchors = <Offset>[
      for (final cell in cells)
        if (cell.zone == barangayName) Offset(cell.x + 0.5, cell.y + 0.5),
    ];
    if (anchors.isEmpty) {
      for (final barangay in city.barangays) {
        if (barangay.name == barangayName) {
          anchors.add(
            Offset(
              barangay.label.dx / gridCellSize,
              barangay.label.dy / gridCellSize,
            ),
          );
        }
      }
    }
    if (anchors.isEmpty) return List<double>.filled(cells.length, 0);
    return cells.map((cell) {
      final center = Offset(cell.x + 0.5, cell.y + 0.5);
      var nearest = double.infinity;
      for (final anchor in anchors) {
        final distance = (anchor - center).distance;
        if (distance < nearest) nearest = distance;
      }
      return nearest;
    }).toList();
  }

  /// Focuses the heat on the preferred barangay.
  ///
  /// When the barangay contains blocks, its best block is the top pick (100)
  /// and the other blocks in it are scored relative to that one. Blocks
  /// outside it stay on the map but are held below 60 and fade with distance.
  /// A barangay too small to hold a block centre falls back to a smooth
  /// distance blend, so the nearest blocks come out on top.
  static List<double> _focusHeat(
    List<double> heat,
    List<double> fits,
    List<bool> inZone,
  ) {
    var zoneBest = 0.0;
    for (var i = 0; i < heat.length; i++) {
      if (inZone[i] && heat[i] > zoneBest) zoneBest = heat[i];
    }
    if (zoneBest > 0) {
      return List<double>.generate(heat.length, (i) {
        final relative = heat[i] / zoneBest;
        if (inZone[i]) return relative;
        return math.min(relative, 1.0) * 0.6 * (0.2 + 0.8 * fits[i]);
      });
    }
    final blended = List<double>.generate(
      heat.length,
      (i) => heat[i] * (0.2 + 0.8 * fits[i]),
    );
    final low = _min(blended);
    final high = _max(blended);
    if (high == low) return List<double>.filled(heat.length, 0);
    return blended.map((value) => (value - low) / (high - low)).toList();
  }

  static List<double> _entropyWeights(
    List<_RawCell> cells,
    List<double> entropy,
  ) {
    final spread = List<double>.generate(3, (factor) {
      final total = cells.fold<double>(
        0,
        (sum, cell) => sum + cell.raw[factor],
      );
      final value =
          -cells.fold<double>(0, (sum, cell) {
            final probability = cell.raw[factor] / total;
            return sum + probability * math.log(probability);
          }) /
          math.log(cells.length);
      entropy[factor] = value;
      return 1 - value;
    });
    final total = spread.reduce((a, b) => a + b);
    return spread.map((value) => value / total).toList();
  }

  static List<double> _normalizedWeights(List<double> weights) {
    if (weights.length != 3 || weights.any((value) => value < 0)) {
      throw ArgumentError.value(
        weights,
        'weights',
        'Expected 3 nonnegative values.',
      );
    }
    final total = weights.fold<double>(0, (sum, value) => sum + value);
    if (total == 0) {
      throw ArgumentError.value(
        weights,
        'weights',
        'At least one weight must be positive.',
      );
    }
    return weights.map((value) => value / total).toList();
  }

  static List<double> _column(List<List<double>> values, int index) =>
      values.map((value) => value[index]).toList();

  static double _min(Iterable<double> values) =>
      values.reduce((a, b) => a < b ? a : b);

  static double _max(Iterable<double> values) =>
      values.reduce((a, b) => a > b ? a : b);

  static double _distance(List<double> a, List<double> b) {
    var sum = 0.0;
    for (var i = 0; i < a.length; i++) {
      sum += math.pow(a[i] - b[i], 2).toDouble();
    }
    return math.sqrt(sum);
  }
}

class _RawCell {
  const _RawCell({
    required this.x,
    required this.y,
    required this.zone,
    required this.raw,
  });

  final int x;
  final int y;
  final String zone;
  final List<double> raw;
}
