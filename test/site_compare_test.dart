import 'package:flutter_test/flutter_test.dart';
import 'package:terragen_ph/business_profile.dart';
import 'package:terragen_ph/site_compare.dart';
import 'package:terragen_ph/site_data.dart';
import 'package:terragen_ph/site_scoring.dart';

const _weights = [40.0, 30.0, 30.0];

Future<(CityData, ScoringResult, BusinessProfile)> _setup([
  String type = 'Carinderia',
  bool screening = true,
]) async {
  final city = await CityData.loadBundled();
  final profile = BusinessProfile(
    type: businessTypeById(type),
    product: '',
  );
  final result = SiteScorer(city).compute(
    schoolRadiusMeters: 500,
    useEntropy: true,
    customWeights: _weights,
    profile: profile,
    hazardScreening: screening,
  );
  return (city, result, profile);
}

String _verdict(int score) => score >= 60 ? 'Strong' : 'Low';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Site stats count what is nearby and agree with the sources', () async {
    final (city, result, profile) = await _setup();
    final cell = result.best;
    final stats = siteStats(
      city: city,
      cell: cell,
      radiusMeters: 500,
      profile: profile,
    );
    expect(stats.sources, stats.kinds.values.fold(0, (a, b) => a + b));
    expect(stats.rivals, lessThanOrEqualTo(stats.foodStores));
    expect(stats.kinds.keys.every((k) => profile.trafficWeight(k) > 0), isTrue);
    // Picking only schools leaves only schools.
    final schoolsOnly = siteStats(
      city: city,
      cell: cell,
      radiusMeters: 500,
      profile: profile,
      sources: {TrafficKind.school},
    );
    expect(
      schoolsOnly.kinds.keys.every((k) => k == TrafficKind.school),
      isTrue,
    );
    // A wider reach never finds fewer sources.
    final wider = siteStats(
      city: city,
      cell: cell,
      radiusMeters: 1500,
      profile: profile,
    );
    expect(wider.sources, greaterThanOrEqualTo(stats.sources));
    expect(kindSummary({TrafficKind.market: 1, TrafficKind.church: 3}, 3),
        '3 churches · 1 market');
  });

  test('Table rows highlight the best block and nobody on a tie', () async {
    final (city, result, profile) = await _setup('Hardware', false);
    final cells = result.rank().take(3).toList();
    final stats = [
      for (final c in cells)
        siteStats(city: city, cell: c, radiusMeters: 500, profile: profile),
    ];
    final rows = compareRows(
      cells: cells,
      stats: stats,
      screening: result.hazardScreening,
      verdictOf: _verdict,
    );
    expect(rows.map((r) => r.label).toList(), [
      'Overall',
      'Verdict',
      'Foot traffic',
      'Low competition',
      'Lot availability',
      'Hazards',
      'Traffic sources',
      'Rivals nearby',
      'Open lots near',
      'Nearby',
    ]);
    for (final row in rows) {
      expect(row.values, hasLength(3), reason: row.label);
    }
    // The top-ranked block wins "Overall".
    expect(rows.first.winners.first, isTrue);
    expect(rows.first.values.first, '${cells.first.score}/100');
    // Screening off shows "Off" and has no winner.
    final hazards = rows.firstWhere((r) => r.label == 'Hazards');
    expect(hazards.values.every((v) => v == 'Off'), isTrue);
    expect(hazards.winners.any((w) => w), isFalse);
    // Fewer rivals is better.
    const low = CompareRow(
      label: 'Rivals',
      values: ['1', '4'],
      scores: [1, 4],
      higherIsBetter: false,
    );
    expect(low.winners, [true, false]);
    const tie = CompareRow(label: 'x', values: ['2', '2'], scores: [2, 2]);
    expect(tie.winners, [false, false]);
    expect(rows.firstWhere((r) => r.label == 'Verdict').winners.any((w) => w),
        isFalse);
  });

  test('A ruled-out block shows a dash, a hazard word and a reason', () async {
    final (city, result, profile) = await _setup();
    final bad = result.cells.firstWhere((c) => c.isUnsuitable);
    final good = result.best;
    final cells = [good, bad];
    final stats = [
      for (final c in cells)
        siteStats(city: city, cell: c, radiusMeters: 500, profile: profile),
    ];
    final rows = compareRows(
      cells: cells,
      stats: stats,
      screening: true,
      verdictOf: _verdict,
    );
    expect(rows[0].values, ['${good.score}/100', '–']);
    expect(rows[1].values[1], 'Not suitable');
    expect(rows[5].values, ['✓ Clear', '✕ Unsuitable']);
    expect(rows[5].winners, [true, false]);
    final summary = compareSummary(cells, screening: true);
    expect(summary.first, contains('has the highest score'));
    expect(summary[1], contains('is ruled out.'));
    expect(summary[1], contains('away'));
    expect(compareSummary([bad], screening: true).single,
        contains('too close to a hazard'));
  });

  test('Summary names the best block and explains the gap', () async {
    final (_, result, _) = await _setup('Milk tea shop', false);
    final ranked = result.rank();
    final cells = [ranked[0], ranked[ranked.length ~/ 2], ranked.last];
    final summary = compareSummary(cells, screening: false);
    expect(summary, hasLength(3));
    expect(summary[0], contains(siteLabel(cells[0])));
    expect(summary[0], contains('${cells[0].score}/100'));
    expect(summary[1], contains('lower'));
    expect(summary[2], contains('lower'));
  });

  test('Compare holds at most three sites', () {
    expect(maxCompareSites, 3);
  });
}
