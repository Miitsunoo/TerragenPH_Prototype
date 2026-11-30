import 'dart:math' as math;
import 'dart:ui';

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
  });

  final int x;
  final int y;
  final String zone;
  final List<double> raw;
  final List<int> factors;
  final int score;
  final double heat;
  final double closeness;

  String get id => '$x-$y';
  String get blockName => '${String.fromCharCode(65 + x)}${y + 1}';
}

class ScoringResult {
  const ScoringResult({
    required this.cells,
    required this.weights,
    required this.entropy,
  });

  final List<SiteCell> cells;
  final List<double> weights;
  final List<double> entropy;

  SiteCell? cell(String id) {
    for (final candidate in cells) {
      if (candidate.id == id) return candidate;
    }
    return null;
  }

  List<SiteCell> rank({bool byLots = false, String barangay = ''}) {
    final ranked = cells
        .where((cell) => barangay.isEmpty || cell.zone == barangay)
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
  }) {
    final reach = schoolRadiusMeters / metersPerCell + 0.6;
    final competitionReach =
        reach * city.scoringSettings.competitionReachFactor;
    final lotReach = 1.1 * city.scoringSettings.lotReachMeters / 400;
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
              _influence(city.schools, center, reach) + 0.02,
              _influence(city.businesses, center, competitionReach) + 0.02,
              _influence(city.lots, center, lotReach) + 0.02,
            ],
          ),
        );
      }
    }
    if (cells.isEmpty) {
      throw StateError('No Valenzuela grid cells were generated.');
    }

    final entropy = List<double>.filled(3, 0);
    final weights = useEntropy
        ? _entropyWeights(cells, entropy)
        : _normalizedWeights(customWeights);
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

    final scoredCells = List<SiteCell>.generate(cells.length, (index) {
      final raw = cells[index].raw;
      final heat = high == low ? 0.0 : (closeness[index] - low) / (high - low);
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
      );
    });
    return ScoringResult(
      cells: scoredCells,
      weights: weights,
      entropy: entropy,
    );
  }

  static double _influence(
    List<CityPoint> points,
    Offset center,
    double radius,
  ) {
    return points.fold<double>(0, (sum, point) {
      final distance = math.sqrt(
        math.pow(point.cellX - center.dx, 2) +
            math.pow(point.cellY - center.dy, 2),
      );
      return sum + math.exp(-math.pow(distance / radius, 2));
    });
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
