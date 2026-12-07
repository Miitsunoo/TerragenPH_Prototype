import 'package:flutter_test/flutter_test.dart';
import 'package:terragen_ph/business_profile.dart';
import 'package:terragen_ph/site_data.dart';
import 'package:terragen_ph/site_scoring.dart';

BusinessType get _cafe => businessTypeById('Cafe');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('A profile can sell several items', () {
    final profile = BusinessProfile(
      type: _cafe,
      products: ['Milk tea', ' iced coffee ', 'milk tea', '', 'Pastries / snacks'],
    );
    // Trimmed, blanks and repeats (ignoring case) dropped, order kept.
    expect(profile.products, ['Milk tea', 'iced coffee', 'Pastries / snacks']);
    expect(profile.matchedProducts.map((o) => o.name).toList(), [
      'Milk tea',
      'Iced coffee',
      'Pastries / snacks',
    ]);
    expect(profile.matchedProduct?.name, 'Milk tea');
    expect(profile.itemsLabel, 'Milk tea, iced coffee +1 more');
    expect(profile.offerLabel, 'Milk tea, iced coffee +1 more · ${_cafe.label}');
  });

  test('A single product still works the old way', () {
    final profile = BusinessProfile(type: _cafe, product: 'Milk tea');
    expect(profile.products, ['Milk tea']);
    expect(profile.product, 'Milk tea');
    expect(profile.summary, 'Milk tea · ${_cafe.label}');
    expect(BusinessProfile(type: _cafe, product: '').products, isEmpty);
    expect(BusinessProfile(type: _cafe, product: '').summary, _cafe.label);
  });

  test('Student demand is the average across the items', () {
    final tea = _cafe.products.firstWhere((o) => o.name == 'Milk tea');
    final hot = _cafe.products.firstWhere((o) => o.name == 'Hot coffee');
    final both = BusinessProfile(type: _cafe, products: [tea.name, hot.name]);
    expect(both.studentDemand, closeTo((tea.studentDemand + hot.studentDemand) / 2, 1e-9));
    // An item that is not in the catalog counts at the type's default.
    final custom = BusinessProfile(type: _cafe, products: [tea.name, 'Boba pearls']);
    expect(
      custom.studentDemand,
      closeTo((tea.studentDemand + _cafe.defaultStudentDemand) / 2, 1e-9),
    );
    expect(BusinessProfile(type: _cafe).studentDemand, _cafe.defaultStudentDemand);
  });

  test('Selecting every recommended item is recognised', () {
    final all = BusinessProfile(
      type: _cafe,
      products: [for (final option in _cafe.products) option.name],
    );
    expect(all.sellsAllRecommended, isTrue);
    expect(all.itemsLabel, 'All items');
    expect(all.offerLabel, 'All items · ${_cafe.label}');
    final some = BusinessProfile(type: _cafe, products: ['Milk tea']);
    expect(some.sellsAllRecommended, isFalse);
    // Types with no recommended items never count as "all".
    expect(
      BusinessProfile(type: businessTypeById(otherBusinessId), product: 'x')
          .sellsAllRecommended,
      isFalse,
    );
  });

  test('copyWith keeps or replaces the items', () {
    final profile = BusinessProfile(type: _cafe, products: ['Milk tea', 'Hot coffee']);
    expect(profile.copyWith(barangay: 'Malinta').products, profile.products);
    expect(profile.copyWith(product: 'Tea drinks').products, ['Tea drinks']);
    expect(profile.copyWith(products: ['A', 'B']).products, ['A', 'B']);
  });

  test('Several items change the heatmap relative to one', () async {
    final city = await CityData.loadBundled();
    final scorer = SiteScorer(city);
    ScoringResult run(List<String> items) => scorer.compute(
      schoolRadiusMeters: 500,
      useEntropy: true,
      customWeights: const [40, 30, 30],
      profile: BusinessProfile(
        type: businessTypeById('Sari-sari store'),
        products: items,
      ),
    );
    final one = run(['Eggs']);
    final all = run([
      for (final o in businessTypeById('Sari-sari store').products) o.name,
    ]);
    expect(one.rank(), isNotEmpty);
    expect(all.rank().first.score, 100);
    // Eggs sell little to students; the full range sells more, so schools
    // count for more in the full-range heatmap.
    var different = 0;
    for (var i = 0; i < one.cells.length; i++) {
      if ((one.cells[i].factors[0] - all.cells[i].factors[0]).abs() > 1) {
        different++;
      }
    }
    expect(different, greaterThan(0));
  });
}
