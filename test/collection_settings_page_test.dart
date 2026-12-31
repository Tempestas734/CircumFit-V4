import 'package:circumfit_v3/collection_settings_page.dart';
import 'package:circumfit_v3/utils/collection_client.dart';
import 'package:circumfit_v3/utils/protocol_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('stores the collection server address', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(home: CollectionSettingsPage()),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('collection_server_address')),
      'http://192.168.1.20:5000/',
    );
    await tester.tap(find.byKey(const Key('collection_save_address')));
    await tester.pumpAndSettle();

    final preferences = await SharedPreferences.getInstance();
    expect(
      preferences.getString(CollectionClient.serverAddressKey),
      'http://192.168.1.20:5000',
    );
    expect(find.text('Adresse du serveur enregistrée.'), findsOneWidget);
  });

  testWidgets('validates and stores the configured mark distance',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(home: CollectionSettingsPage()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('mark_distance_save')));
    await tester.pumpAndSettle();
    expect(
        find.text('Saisissez la distance entre les marques.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('mark_distance_input')),
      '200,5',
    );
    await tester.tap(find.byKey(const Key('mark_distance_save')));
    await tester.pumpAndSettle();

    final preferences = await SharedPreferences.getInstance();
    expect(
      preferences.getDouble(
        ProtocolSettingsRepository.distanceBetweenMarksKey,
      ),
      200.5,
    );
    expect(
      find.text('Distance entre les marques enregistrée.'),
      findsOneWidget,
    );
  });
}
