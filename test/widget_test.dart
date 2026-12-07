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

Future<void> _signIn(WidgetTester tester) async {
  await tester.pumpWidget(
    const TerraGenPHApp(cityDataLoader: CityData.loadBundled),
  );
  await _pumpUntilSignIn(tester);
  await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Sign-in opens the map and the app sections', (tester) async {
    // A tall surface keeps the whole setup form on screen.
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const TerraGenPHApp(cityDataLoader: CityData.loadBundled),
    );
    await _pumpUntilSignIn(tester);

    expect(find.text('Find the corner\nworth opening on.'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Business setup comes first. Location has no 'Optional' tag.
    expect(find.text('Set up your search'), findsOneWidget);
    expect(find.text('Business type'), findsOneWidget);
    expect(find.text('Product or service'), findsOneWidget);
    expect(find.text('Preferred location'), findsOneWidget);
    expect(find.text('Optional'), findsNothing);

    final submit = find.widgetWithText(FilledButton, 'Show my heatmap');
    await tester.tap(submit);
    await tester.pump();
    expect(find.text('Choose your business type first.'), findsOneWidget);

    await tester.tap(find.text('Café / Beverage Kiosk'));
    await tester.pump();
    await tester.tap(submit);
    await tester.pump();
    expect(
      find.text('Choose or add at least one item you plan to sell.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Milk tea'));
    await tester.pump();
    await tester.tap(submit);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Milk tea · Café / Beverage Kiosk'), findsOneWidget);
    expect(find.text('Anywhere in Valenzuela'), findsOneWidget);
    expect(find.text('TerraGenPH'), findsOneWidget);
    expect(find.text('Valenzuela City · 33 barangays'), findsOneWidget);
    expect(find.text('Top pick in Valenzuela'), findsOneWidget);

    // The map legend uses the research walkthrough's terms.
    expect(find.text('Customer infra'), findsOneWidget);
    expect(find.text('Competitors'), findsOneWidget);
    expect(find.text('Available space'), findsWidgets);

    // Tabs: Map, Compare, Message, Saved, Profile (there is no Ranking tab).
    expect(find.text('Ranking'), findsNothing);
    await tester.tap(find.text('Compare').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Nothing to compare yet'), findsOneWidget);
    expect(find.text('Save analysis'), findsOneWidget);
    expect(find.text('Add location'), findsOneWidget);

    await tester.tap(find.text('Message').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('No messages yet'), findsOneWidget);

    await tester.tap(find.text('Saved').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('No saved listings yet'), findsOneWidget);

    await tester.tap(find.text('Profile').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Save changes'), findsOneWidget);

    // Scoring and safety settings open from the map's sliders button.
    await tester.tap(find.text('Map').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('How scores work'), findsOneWidget);
    expect(find.text('Auto (Entropy)'), findsOneWidget);
  });

  testWidgets('Setup offers the 14 business types from the walkthrough', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await _signIn(tester);

    // The business types are all listed, with no category step.
    expect(find.text('Eatery / Karinderya / Food Stall'), findsOneWidget);
    expect(find.text('Sari-Sari Store / Convenience Store'), findsOneWidget);
    expect(find.text('Pet Supplies & Feeds Store'), findsOneWidget);
    expect(find.text('Retail & shops'), findsNothing);

    // Search narrows the list.
    await tester.enterText(find.byType(TextField).first, 'pharm');
    await tester.pump();
    expect(find.text('Pharmacy / Drugstore'), findsOneWidget);
    expect(find.text('Sari-Sari Store / Convenience Store'), findsNothing);
    // "Other business" is always offered so nothing is left out.
    expect(find.text('Other business'), findsOneWidget);

    await tester.tap(find.text('Pharmacy / Drugstore'));
    await tester.pump();
    await tester.tap(find.text('OTC medicines'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Show my heatmap'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('OTC medicines · Pharmacy / Drugstore'), findsOneWidget);
  });

  testWidgets('Setup lets you sell several items, with Select all', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await _signIn(tester);
    await tester.tap(find.text('Café / Beverage Kiosk'));
    await tester.pump();
    expect(find.text('Select all'), findsOneWidget);
    expect(
      find.text('Choose at least one item. You can sell several.'),
      findsOneWidget,
    );

    // Pick two recommended items.
    await tester.tap(find.text('Milk tea'));
    await tester.pump();
    await tester.tap(find.text('Hot coffee'));
    await tester.pump();
    expect(find.text('2 items selected'), findsOneWidget);

    // Add one of your own.
    await tester.enterText(
      find.widgetWithText(TextField, 'Add another item'),
      'Boba pearls',
    );
    await tester.tap(find.byTooltip('Add item'));
    await tester.pump();
    expect(find.text('3 items selected'), findsOneWidget);
    expect(find.text('Boba pearls'), findsOneWidget);

    // Select all adds the rest of the recommended items and keeps yours.
    await tester.tap(find.text('Select all'));
    await tester.pump();
    expect(find.text('7 items selected'), findsOneWidget);
    expect(find.text('Clear all'), findsOneWidget);

    // Clear all removes the recommended ones but keeps yours.
    await tester.tap(find.text('Clear all'));
    await tester.pump();
    expect(find.text('1 item selected'), findsOneWidget);
    expect(find.text('Select all'), findsOneWidget);
  });

  testWidgets('Selecting all recommended items shows "All items"', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await _signIn(tester);
    await tester.tap(find.text('Bakery / Bakeshop'));
    await tester.pump();
    await tester.tap(find.text('Select all'));
    await tester.pump();
    expect(find.text('5 items selected'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Show my heatmap'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('All items · Bakery / Bakeshop'), findsOneWidget);
  });

  testWidgets('Storefront listings show photos, address and owner details', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await _signIn(tester);
    await tester.tap(find.text('Bakery / Bakeshop'));
    await tester.pump();
    await tester.tap(find.text('Select all'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Show my heatmap'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Open the available storefronts for the selected block.
    await tester.tap(find.widgetWithText(FilledButton, 'Available space'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Storefront for lease'), findsWidgets);
    expect(find.textContaining('Valenzuela City 1440'), findsWidgets);
    expect(find.text('View details'), findsWidgets);

    // The details page has the address, description and owner section.
    await tester.tap(find.text('View details').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Listing details'), findsOneWidget);
    expect(find.text('Exact address'), findsOneWidget);
    expect(find.text('About this space'), findsOneWidget);
    expect(find.text('Features'), findsOneWidget);
    expect(find.text('Lease details'), findsOneWidget);

    // Sending an inquiry from the details page updates the button.
    await tester.tap(find.text('Send inquiry'));
    await tester.pump();
    expect(find.text('Inquiry sent · Unsend'), findsOneWidget);
  });

  testWidgets('Forgot password checks the account email', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const TerraGenPHApp(cityDataLoader: CityData.loadBundled),
    );
    await _pumpUntilSignIn(tester);

    await tester.tap(find.text('Forgot password?'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Forgot password'), findsOneWidget);

    final fields = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.at(0), 'nobody@example.com');
    await tester.enterText(fields.at(1), 'secret123');
    await tester.enterText(fields.at(2), 'secret123');
    await tester.tap(find.text('Update password'));
    await tester.pump();
    expect(find.text('No account uses that email.'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Forgot password'), findsNothing);
  });
}
