/// Side-by-side comparison of up to three blocks, ported from the HTML
/// mockup's Compare tab: the table rows, the "best in row" highlight and the
/// plain-language summary.
library;

import 'dart:math' as math;

import 'business_profile.dart';
import 'site_data.dart';
import 'site_scoring.dart';

/// How many blocks can be compared at once.
const int maxCompareSites = 3;

/// What is around one block, counted within the school/foot-traffic reach.
class SiteStats {
  const SiteStats({
    required this.sources,
    required this.kinds,
    required this.rivals,
    required this.foodStores,
    required this.lots,
  });

  /// Foot-traffic sources that count for the business (schools included).
  final int sources;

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
  if (counts(TrafficKind.school)) {
    final n = city.schools.where((p) => blocksAway(p) <= reach).length;
    if (n > 0) kinds[TrafficKind.school] = n;
  }
  for (final source in city.trafficSources) {
    if (counts(source.kind) && blocksAway(source) <= reach) {
      kinds[source.kind] = (kinds[source.kind] ?? 0) + 1;
    }
  }
  final nearbyStores = city.businesses.where((b) => blocksAway(b) <= reach);
  return SiteStats(
    sources: kinds.values.fold(0, (a, b) => a + b),
    kinds: kinds,
    rivals: nearbyStores
        .where((b) => profile?.isDirectCompetitor(b.type) ?? true)
        .length,
    foodStores: nearbyStores.length,
    lots: city.lots.where((p) => blocksAway(p) <= lotReach).length,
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
    this.higherIsBetter = true,
    this.compact = false,
  });

  final String label;

  /// What to show for each block.
  final List<String> values;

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

/// "Barangay (block G11)".
String siteLabel(SiteCell cell) => '${cell.zone} (block ${cell.blockName})';

/// The table for [cells], in the mockup's row order.
///
/// [verdictOf] turns a score into a word such as "Strong".
List<CompareRow> compareRows({
  required List<SiteCell> cells,
  required List<SiteStats> stats,
  required bool screening,
  required String Function(int score) verdictOf,
}) {
  assert(cells.length == stats.length);
  List<double> each(num Function(int i) value) => [
    for (var i = 0; i < cells.length; i++) value(i).toDouble(),
  ];
  int factor(int i, int index) => cells[i].factors[index].round();
  const hazardText = ['✓ Clear', '! Caution', '✕ Unsuitable'];
  return [
    CompareRow(
      label: 'Overall',
      values: [
        for (final c in cells) c.isUnsuitable ? '–' : '${c.score}/100',
      ],
      scores: each((i) => cells[i].isUnsuitable ? -1 : cells[i].score),
    ),
    CompareRow(
      label: 'Verdict',
      values: [
        for (final c in cells)
          c.isUnsuitable ? 'Not suitable' : verdictOf(c.score),
      ],
    ),
    CompareRow(
      label: 'Foot traffic',
      values: [for (var i = 0; i < cells.length; i++) '${factor(i, 0)}'],
      scores: each((i) => factor(i, 0)),
    ),
    CompareRow(
      label: 'Low competition',
      values: [for (var i = 0; i < cells.length; i++) '${100 - factor(i, 1)}'],
      scores: each((i) => 100 - factor(i, 1)),
    ),
    CompareRow(
      label: 'Lot availability',
      values: [for (var i = 0; i < cells.length; i++) '${factor(i, 2)}'],
      scores: each((i) => factor(i, 2)),
    ),
    CompareRow(
      label: 'Hazards',
      values: [
        for (final c in cells)
          screening ? hazardText[c.safety.level.index] : 'Off',
      ],
      scores: screening ? each((i) => -cells[i].safety.level.index) : null,
    ),
    CompareRow(
      label: 'Nearby infra',
      values: [for (final s in stats) '${s.sources}'],
      scores: each((i) => stats[i].sources),
    ),
    CompareRow(
      label: 'Competitors',
      values: [for (final s in stats) '${s.rivals}'],
      scores: each((i) => stats[i].rivals),
      higherIsBetter: false,
    ),
    CompareRow(
      label: 'Available space',
      values: [for (final s in stats) '${s.lots}'],
      scores: each((i) => stats[i].lots),
    ),
    CompareRow(
      label: 'Nearby',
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
List<String> compareSummary(List<SiteCell> cells, {required bool screening}) {
  final ok = cells.where((c) => !c.isUnsuitable).toList();
  if (ok.isEmpty) {
    return const [
      'Every site here is too close to a hazard for this business. Try other blocks, or check the safety distances under Scoring and safety (the sliders button on the map).',
    ];
  }
  final best = ok.reduce((a, b) => b.score > a.score ? b : a);
  final lines = <String>[
    '${siteLabel(best)} has the highest score at ${best.score}/100'
        '${screening && best.safety.isCaution ? ', but check the hazard nearby before visiting' : ''}.',
  ];
  final gaps = [
    _Gap('weaker foot traffic', 'foot traffic', (c) => c.factors[0].round()),
    _Gap(
      'heavier competition',
      'lighter competition',
      (c) => 100 - c.factors[1].round(),
    ),
    _Gap('less available space', 'available space', (c) => c.factors[2].round()),
  ];
  for (final c in cells) {
    if (identical(c, best)) continue;
    if (c.isUnsuitable) {
      lines.add('${siteLabel(c)} is ruled out. ${c.safety.reasons.first}.');
      continue;
    }
    // Biggest shortfall first; ties keep the table order.
    final order = [
      for (var i = 0; i < gaps.length; i++)
        (gap: gaps[i], diff: gaps[i].value(best) - gaps[i].value(c), at: i),
    ]..sort((a, b) => b.diff != a.diff ? b.diff - a.diff : a.at - b.at);
    final worst = order.first;
    final lead = order.last;
    final points = best.score - c.score;
    var text =
        '${siteLabel(c)} scores $points point${points == 1 ? '' : 's'} lower'
        '${worst.diff >= 8 ? ', mostly from ${worst.gap.weaker}' : ''}.';
    if (lead.diff <= -8) {
      text += ' It is better than ${siteLabel(best)} for ${lead.gap.better}.';
    }
    if (screening && c.safety.isCaution) {
      text += ' Hazard caution: ${c.safety.reasons.first}.';
    }
    lines.add(text);
  }
  return lines;
}
