import 'package:flutter_test/flutter_test.dart';
import '../lib/business_profile.dart';

void main() {
  test('synchronized business types and products affect competition', () {
    final pharmacy = BusinessProfile(type: businessTypes.firstWhere((t) => t.id == 'Pharmacy'));
    expect(pharmacy.isDirectCompetitor('Pharmacy / Drugstore'), isTrue);
    expect(pharmacy.isDirectCompetitor('Bakery'), isFalse);
    final cafe = BusinessProfile(type: businessTypes.firstWhere((t) => t.id == 'Cafe'), product: 'Iced coffee');
    expect(cafe.isDirectCompetitor('Other', 'Tea; Iced coffee'), isTrue);
    expect(cafe.isDirectCompetitor('Pharmacy'), isFalse);
  });
}
