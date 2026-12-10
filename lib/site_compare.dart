/// Side-by-side comparison of up to three blocks, ported from the HTML
/// mockup's Compare tab: the table rows, the "best in row" highlight and the
/// plain-language summary.
library;

import 'dart:math' as math;

import 'area_info.dart';
import 'business_profile.dart';
import 'site_data.dart';
import 'site_scoring.dart';

/// How many blocks can be compared at once.
const int maxCompareSites = 3;

/// What is around one block, counted within the school/foot-traffic reach.
class SiteStats {
  const SiteStats({
    required this.sources,
    this.nearbyPlaces = const [],
    required this.kinds,
    required this.rivals,
    required this.foodStores,
    required this.lots,
  });

  /// Foot-traffic sources that count for the business (schools included).
  final int sources;
  final List<NearbyPlace> nearbyPlaces;

  /// Those sources by kind.
  final Map<TrafficKind, int> kinds;

  /// Food stores that compete directly with the business.
  final int rivals;

  /// All food stores nearby.
  final int foodStores;

  /// Open commercial lots nearby.
  final int lots;
}

/// Counts what is near [cell]. This is the same counting the map's block
/// sheet shows, so the two never disagree.
SiteStats siteStats({
  required CityData city,
  required SiteCell cell,
  required double radiusMeters,
  BusinessProfile? profile,
  Set<TrafficKind>? sources,
  bool includePlaceDetails = false,
}) {
  final reach = radiusMeters / metersPerCell + 0.6;
  final lotReach = 1.1 * city.scoringSettings.lotReachMeters / 400;
  double blocksAway(CityPoint point) => math.sqrt(
    math.pow(point.cellX - cell.x - 0.5, 2) +
        math.pow(point.cellY - cell.y - 0.5, 2),
  );
  bool counts(TrafficKind kind) =>
      (profile == null
          ? kind == TrafficKind.school
          : profile.trafficWeight(kind) > 0) &&
      (sources?.contains(kind) ?? true);

  final kinds = <TrafficKind, int>{};
  final nearby = <NearbyPlace>[];
  void record(CityPoint point, TrafficKind kind) {
    if (!counts(kind)) return;
    final meters = blocksAway(point) * gridCellSize / city.projection.scale;
    final withinRadius = meters <= radiusMeters;
    if (withinRadius) kinds[kind] = (kinds[kind] ?? 0) + 1;
    // Only places inside the search radius are listed.
    if (includePlaceDetails && withinRadius) {
      nearby.add(NearbyPlace(
        name: AreaInfo.cleanName(point.name),
        category: AreaInfo.categoryLabel(kind),
        meters: meters.round(),
      ));
    }
  }

  for (final school in city.schools) {
    record(school, TrafficKind.school);
  }
  for (final source in city.trafficSources) {
    record(source, source.kind);
  }
  int nearestFirst(NearbyPlace a, NearbyPlace b) => a.meters.compareTo(b.meters);
  nearby.sort(nearestFirst);
  final nearbyStores = city.businesses.where((b) => blocksAway(b) <= reach);
  return SiteStats(
    sources: kinds.values.fold(0, (a, b) => a + b),
    kinds: kinds,
    nearbyPlaces: nearby,
    rivals: nearbyStores
        .where((b) => profile?.isDirectCompetitor(b.type) ?? true)
        .length,
    foodStores: nearbyStores.length,
    lots: city.lots
        .where(
          (p) =>
              blocksAway(p) <= lotReach &&
              (profile?.acceptsSpace(p.spaceTypes) ?? true),
        )
        .length,
  );
}

/// "3 markets · 2 churches", most common kinds first.
String kindSummary(Map<TrafficKind, int> kinds, int max, [String sep = ' · ']) {
  final entries = kinds.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  return entries.take(max).map((e) => e.key.count(e.value)).join(sep);
}

/// One row of the comparison table.
class CompareRow {
  const CompareRow({
    required this.label,
    required this.values,
    this.scores,
    this.description,
    this.higherIsBetter = true,
    this.compact = false,
  });

  final String label;

  /// What to show for each block.
  final List<String> values;

  /// Short explanation of what the row helps the user understand.
  final String? description;

  /// Numbers used to find the best block. Null when the row has no winner.
  final List<double>? scores;
  final bool higherIsBetter;

  /// Smaller, left-aligned text (the "Nearby" row).
  final bool compact;

  /// Which blocks are best in this row. Nobody wins a tie.
  List<bool> get winners {
    final s = scores;
    if (s == null || s.isEmpty) return List.filled(values.length, false);
    final best = higherIsBetter ? s.reduce(math.max) : s.reduce(math.min);
    final mixed = s.any((v) => v != best);
    return [for (final v in s) mixed && v == best];
  }
}

/// "Barangay".
String siteLabel(SiteCell cell) => cell.zone;

/// The closest place with a real name to [cell] (a school, market, church and
/// so on), or null when none is within [maxMeters]. Bundled sample points and
/// placeholder names such as "School 8" are skipped.
String? nearestLandmark(
  CityData city,
  SiteCell cell, {
  double maxMeters = 1000,
}) {
  String? best;
  var bestMeters = maxMeters;
  void check(CityPoint point) {
    final name = AreaInfo.cleanName(point.name);
    if (isPlaceholderName(name) || name.toLowerCase().startsWith('sample')) {
      return;
    }
    final meters = math.sqrt(
          math.pow(point.cellX - cell.x - 0.5, 2) +
              math.pow(point.cellY - cell.y - 0.5, 2),
        ) *
        metersPerCell;
    if (meters < bestMeters) {
      bestMeters = meters;
      best = name;
    }
  }

  city.schools.forEach(check);
  city.trafficSources.forEach(check);
  return best;
}

/// A name for each compared block, used in place of the letters A, B and C.
///
/// The name is the barangay. When two blocks share a barangay, the closest
/// named landmark tells them apart ("Coloong · near Coloong Elementary
/// School"), and a number is added if they still match.
List<String> siteNames(CityData city, List<SiteCell> cells) {
  final zoneCounts = <String, int>{};
  for (final cell in cells) {
    zoneCounts[cell.zone] = (zoneCounts[cell.zone] ?? 0) + 1;
  }
  final names = [
    for (final cell in cells)
      if ((zoneCounts[cell.zone] ?? 0) > 1)
        switch (nearestLandmark(city, cell)) {
          final landmark? => '${cell.zone} · near $landmark',
          null => cell.zone,
        }
      else
        cell.zone,
  ];
  final nameCounts = <String, int>{};
  for (final name in names) {
    nameCounts[name] = (nameCounts[name] ?? 0) + 1;
  }
  final seen = <String, int>{};
  return [
    for (final name in names)
      if ((nameCounts[name] ?? 0) > 1)
        '$name (site ${seen[name] = (seen[name] ?? 0) + 1})'
      else
        name,
  ];
}

/// The table for [cells], in the mockup's row order.
///
/// [verdictOf] turns a score into a word such as "Strong".
List<CompareRow> compareRows({
  required List<SiteCell> cells,
  required List<SiteStats> stats,
  required String Function(int score) verdictOf,
}) {
  assert(cells.length == stats.length);
  List<double> each(num Function(int i) value) => [
    for (var i = 0; i < cells.length; i++) value(i).toDouble(),
  ];
  return [
    CompareRow(
      label: 'Overall',
      description: 'See the combined site suitability score and identify the strongest option.',
      values: [for (final c in cells) '${c.score}/100'],
      scores: each((i) => cells[i].score),
    ),
    CompareRow(
      label: 'Verdict',
      description: 'A quick interpretation of the overall score.',
      values: [for (final c in cells) verdictOf(c.score)],
    ),
    CompareRow(
      label: 'Nearby infrastructure',
      description: 'Customer-generating places found within the active search radius.',
      values: [for (final s in stats) '${s.sources}'],
      scores: each((i) => stats[i].sources),
    ),
    CompareRow(
      label: 'Competitors',
      description: 'Similar businesses near each site; fewer may reduce direct competition.',
      values: [for (final s in stats) '${s.rivals}'],
      scores: each((i) => stats[i].rivals),
      higherIsBetter: false,
    ),
    CompareRow(
      label: 'Available space',
      description: 'Commercial spaces represented near each site; more options improve flexibility.',
      values: [for (final s in stats) '${s.lots}'],
      scores: each((i) => stats[i].lots),
    ),
    CompareRow(
      label: 'Nearby',
      description: 'A quick breakdown of the most common nearby infrastructure types.',
      values: [
        for (final s in stats)
          s.kinds.isEmpty ? 'None' : kindSummary(s.kinds, 3, '\n'),
      ],
      compact: true,
    ),
  ];
}

class _Gap {
  const _Gap(this.weaker, this.better, this.value);

  /// Phrase for when a block is behind ("weaker foot traffic").
  final String weaker;

  /// Phrase for when a block is ahead ("foot traffic").
  final String better;
  final int Function(SiteCell cell) value;
}

/// A few plain sentences about which block is best and why the others trail.
///
/// [names] are the labels from [siteNames], in the same order as [cells]; the
/// barangay is used when they are not given.
List<String> compareSummary(List<SiteCell> cells, {List<String>? names}) {
  String label(SiteCell cell) {
    final i = cells.indexOf(cell);
    return names != null && i >= 0 && i < names.length
        ? names[i]
        : siteLabel(cell);
  }

  final best = cells.reduce((a, b) => b.score > a.score ? b : a);
  final lines = <String>[
    '${label(best)} has the highest score at ${best.score}/100.',
  ];
  final gaps = [
    _Gap('weaker nearby customer sources', 'nearby customer sources', (c) => c.factors[0].round()),
    _Gap(
      'heavier competition',
      'lighter competition',
      (c) => 100 - c.factors[1].round(),
    ),
    _Gap('less available space', 'available space', (c) => c.factors[2].round()),
  ];
  for (final c in cells) {
    if (identical(c, best)) continue;
    // Biggest shortfall first; ties keep the table order.
    final order = [
      for (var i = 0; i < gaps.length; i++)
        (gap: gaps[i], diff: gaps[i].value(best) - gaps[i].value(c), at: i),
    ]..sort((a, b) => b.diff != a.diff ? b.diff - a.diff : a.at - b.at);
    final worst = order.first;
    final lead = order.last;
    final points = best.score - c.score;
    var text =
        '${label(c)} scores $points point${points == 1 ? '' : 's'} lower'
        '${worst.diff >= 8 ? ', mostly from ${worst.gap.weaker}' : ''}.';
    if (lead.diff <= -8) {
      text += ' It is better than ${label(best)} for ${lead.gap.better}.';
    }
    lines.add(text);
  }
  return lines;
}
