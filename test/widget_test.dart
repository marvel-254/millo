import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:millo_app/main.dart';

void main() {
  // Keep tests offline and fast: use the fallback font instead of fetching.
  GoogleFonts.config.allowRuntimeFetching = false;

  testWidgets('Welcome screen renders the value prop and call to action',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MilloApp());
    await tester.pumpAndSettle();

    expect(find.text('Your inbox, without the noise'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(find.text('Sam Rivera'), findsOneWidget);
  });

  testWidgets('Welcome screen fits a small phone without overflow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MilloApp());
    await tester.pumpAndSettle();

    expect(find.text('Your inbox, without the noise'), findsOneWidget);
    expect(find.byType(CustomScrollView), findsOneWidget);
  });
}