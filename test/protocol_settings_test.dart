import 'package:circumfit_v3/utils/protocol_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('mark distance validation', () {
    test('rejects empty, non-numeric and non-positive values', () {
      for (final input in ['', 'abc', '0', '-5']) {
        expect(validateMarkDistanceInput(input), isNotNull, reason: input);
      }
    });

    test('enforces inclusive safety bounds', () {
      expect(validateMarkDistanceInput('49'), isNotNull);
      expect(validateMarkDistanceInput('50'), isNull);
      expect(validateMarkDistanceInput('1000'), isNull);
      expect(validateMarkDistanceInput('1001'), isNotNull);
    });

    test('accepts comma and point decimal separators', () {
      expect(parseMarkDistanceInput('200,5'), 200.5);
      expect(parseMarkDistanceInput('200.5'), 200.5);
    });
  });

  test('distance persists across repository instances', () async {
    SharedPreferences.setMockInitialValues({});
    final first = ProtocolSettingsRepository();
    expect(await first.loadDistanceBetweenMarksCm(), isNull);
    await first.saveDistanceBetweenMarksCm(200.5);

    final recreated = ProtocolSettingsRepository();
    expect(await recreated.loadDistanceBetweenMarksCm(), 200.5);
  });
}
