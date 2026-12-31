import 'package:shared_preferences/shared_preferences.dart';

const double minimumMarkDistanceCm = 50;
const double maximumMarkDistanceCm = 1000;

String? validateMarkDistanceInput(String input) {
  final value = input.trim();
  if (value.isEmpty) return 'Saisissez la distance entre les marques.';

  final parsed = double.tryParse(value.replaceAll(',', '.'));
  if (parsed == null || !parsed.isFinite) {
    return 'Saisissez une distance numérique valide.';
  }
  if (parsed <= 0) return 'La distance doit être supérieure à zéro.';
  if (parsed < minimumMarkDistanceCm || parsed > maximumMarkDistanceCm) {
    return 'La distance doit être comprise entre '
        '${minimumMarkDistanceCm.toInt()} et '
        '${maximumMarkDistanceCm.toInt()} cm.';
  }
  return null;
}

double? parseMarkDistanceInput(String input) {
  if (validateMarkDistanceInput(input) != null) return null;
  return double.parse(input.trim().replaceAll(',', '.'));
}

class ProtocolSettingsException implements Exception {
  const ProtocolSettingsException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ProtocolSettingsRepository {
  static const String distanceBetweenMarksKey =
      'circumfit_distance_between_marks_cm_v1';

  Future<double?> loadDistanceBetweenMarksCm() async {
    final preferences = await SharedPreferences.getInstance();
    final stored = preferences.get(distanceBetweenMarksKey);
    if (stored == null) return null;
    if (stored is! num ||
        !stored.toDouble().isFinite ||
        stored < minimumMarkDistanceCm ||
        stored > maximumMarkDistanceCm) {
      throw const ProtocolSettingsException(
        'La distance enregistrée est invalide. Vérifiez les réglages.',
      );
    }
    return stored.toDouble();
  }

  Future<void> saveDistanceBetweenMarksCm(double distanceCm) async {
    if (!distanceCm.isFinite ||
        distanceCm < minimumMarkDistanceCm ||
        distanceCm > maximumMarkDistanceCm) {
      throw const ProtocolSettingsException(
        'La distance doit être comprise entre 50 et 1000 cm.',
      );
    }
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setDouble(
      distanceBetweenMarksKey,
      distanceCm,
    );
    if (!saved) {
      throw const ProtocolSettingsException(
        'La distance entre les marques n’a pas pu être enregistrée.',
      );
    }
  }
}
