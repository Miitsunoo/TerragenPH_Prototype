import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:terragen_ph/main.dart';
import 'package:terragen_ph/site_data.dart';

Future<void> _pumpUntilSignIn(WidgetTester tester) async {
  for (
    var attempt = 0;
    attempt < 50 &&
        find.widgetWithText(FilledButton, 'Sign in').evaluate().isEmpty;
    attempt++
  ) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(find.widgetWithText(FilledButton, 'Sign in'), findsOneWidget);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Sign-in opens the map and app sections', (tester) async {
    await tester.pumpWidget(
      const TerraGenPHApp(cityDataLoader: CityData.loadBundled),
    );
    await _pumpUntilSignIn(tester);

    expect(find.text('Find the corner\nworth opening on.'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('TerraGenPH'), findsOneWidget);
    expect(find.text('Valenzuela City · 33 barangays'), findsOneWidget);
    expect(find.text('Top pick in Valenzuela'), findsOneWidget);

    await tester.tap(find.text('Ranking').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Best blocks'), findsOneWidget);

    await tester.tap(find.text('Model').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('How scores work'), findsOneWidget);
    expect(find.text('Auto (Entropy)'), findsOneWidget);
  });
}
