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
    // A tall surface keeps the whole setup form on screen.
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const TerraGenPHApp(cityDataLoader: CityData.loadBundled),
    );
    await _pumpUntilSignIn(tester);

    expect(find.text('Find the corner\nworth opening on.'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Business setup comes first. Location is optional.
    expect(find.text('Set up your search'), findsOneWidget);
    expect(find.text('Business type'), findsOneWidget);
    expect(find.text('Product or service'), findsOneWidget);
    expect(find.text('Preferred location'), findsOneWidget);
    expect(find.text('Optional'), findsOneWidget);

    final submit = find.widgetWithText(FilledButton, 'Show my heatmap');
    await tester.tap(submit);
    await tester.pump();
    expect(find.text('Choose your business type first.'), findsOneWidget);

    await tester.tap(find.text('Milk tea shop'));
    await tester.pump();
    await tester.tap(submit);
    await tester.pump();
    expect(find.text('Enter the product or service you plan to offer.'), findsOneWidget);

    await tester.tap(find.text('Classic milk tea'));
    await tester.pump();
    await tester.tap(submit);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Classic milk tea · Milk tea shop'), findsOneWidget);
    expect(find.text('Anywhere in Valenzuela'), findsOneWidget);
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

  testWidgets('Setup offers every kind of business, not only food', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const TerraGenPHApp(cityDataLoader: CityData.loadBundled),
    );
    await _pumpUntilSignIn(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Browse by category.
    expect(find.text('Sari-sari store'), findsNothing);
    await tester.tap(find.text('Retail & shops'));
    await tester.pump();
    expect(find.text('Sari-sari store'), findsOneWidget);
    expect(find.text('Milk tea shop'), findsNothing);

    // Search across all categories.
    await tester.enterText(find.byType(TextField).first, 'pharm');
    await tester.pump();
    expect(find.text('Pharmacy / drugstore'), findsOneWidget);
    expect(find.text('Sari-sari store'), findsNothing);
    // "Other business" is always offered so nothing is left out.
    expect(find.text('Other business'), findsOneWidget);

    await tester.tap(find.text('Pharmacy / drugstore'));
    await tester.pump();
    await tester.tap(find.text('Medicines'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Show my heatmap'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Medicines · Pharmacy / drugstore'), findsOneWidget);
  });
}
