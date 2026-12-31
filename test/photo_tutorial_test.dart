import 'package:circumfit_v3/photo_tutorial_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('one-page guide displays the configured marks and protocol',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: const PhotoTutorialPage(distanceBetweenMarksCm: 200.5),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('200,5 cm'), findsOneWidget);
    expect(find.textContaining('patient est torse nu'), findsOneWidget);
    expect(find.textContaining('consentement'), findsOneWidget);
    expect(find.textContaining('ne bouge pas horizontalement'), findsOneWidget);
    expect(find.byType(PageView), findsNothing);
  });
}
