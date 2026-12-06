import 'package:circumfit_v3/results_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('does not show a collection error when no server is configured',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(
        home: ResultsPage(
          waistCircumference: 90,
          bri: 3.2,
          frontWidthAppCm: 31,
          sideDepthAppCm: 26,
          heightCm: 170,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('collection_delivery_status')), findsNothing);
    expect(find.byKey(const Key('collection_retry')), findsNothing);
  });
}
