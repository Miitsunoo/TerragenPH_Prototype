import 'package:flutter_test/flutter_test.dart';
import 'package:terragen_ph/site_context.dart';

void main() {
  test('Placeholder names are recognised', () {
    for (final name in ['School 8', 'school', 'Elementary School 3', '', null]) {
      expect(isPlaceholderName(name), isTrue, reason: '$name');
    }
    for (final name in [
      'Coloong Elementary School',
      'Barangay Outpost',
      'Public clinic',
      'Website school',
    ]) {
      expect(isPlaceholderName(name), isFalse, reason: name);
    }
  });
}
