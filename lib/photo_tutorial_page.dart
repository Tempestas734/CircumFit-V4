import 'package:flutter/material.dart';

Future<bool> showPhotoTutorial(
  BuildContext context, {
  required double distanceBetweenMarksCm,
}) async {
  final understood = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => PhotoTutorialPage(
        distanceBetweenMarksCm: distanceBetweenMarksCm,
      ),
    ),
  );
  return understood ?? false;
}

class PhotoTutorialPage extends StatelessWidget {
  const PhotoTutorialPage({
    super.key,
    required this.distanceBetweenMarksCm,
  });

  final double distanceBetweenMarksCm;

  String get _formattedDistance =>
      distanceBetweenMarksCm == distanceBetweenMarksCm.roundToDouble()
          ? distanceBetweenMarksCm.toInt().toString()
          : distanceBetweenMarksCm.toString().replaceAll('.', ',');

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Mode d’emploi — photos')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    'Une installation identique pour les deux photos',
                    style: textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  _buildFloorDiagram(context),
                  const SizedBox(height: 20),
                  _instruction(
                    context,
                    icon: Icons.straighten,
                    text:
                        'Placez les pieds du patient et le téléphone sur leurs '
                        'marques. Distance configurée : $_formattedDistance cm.',
                  ),
                  _instruction(
                    context,
                    icon: Icons.phone_android,
                    text:
                        'Gardez le téléphone sur sa marque. Montez ou descendez '
                        'le téléphone pour aligner le bassin sur la ligne.',
                  ),
                  _instruction(
                    context,
                    icon: Icons.crop_free,
                    text: 'Gardez la tête et les pieds visibles. Le téléphone '
                        'reste droit et ne bouge pas horizontalement entre '
                        'la vue de face et la vue de profil.',
                  ),
                  _instruction(
                    context,
                    icon: Icons.checkroom,
                    text: 'Selon le protocole, le patient est torse nu.',
                  ),
                  _instruction(
                    context,
                    icon: Icons.verified_user,
                    text:
                        'Vérifiez le consentement avant les photos et préservez '
                        'l’intimité du patient pendant toute la prise.',
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('photo_tutorial_continue'),
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('J’ai compris, commencer'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFloorDiagram(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: _floorMark(
                icon: Icons.accessibility_new,
                label: 'Marque\ndu patient',
                color: colorScheme.primary,
              ),
            ),
            Expanded(
              flex: 2,
              child: Column(
                children: [
                  Text(
                    '$_formattedDistance cm',
                    key: const Key('tutorial_mark_distance'),
                    textAlign: TextAlign.center,
                    style: textDistanceStyle(context),
                  ),
                  const SizedBox(height: 8),
                  Container(height: 2, color: colorScheme.primary),
                ],
              ),
            ),
            Expanded(
              child: _floorMark(
                icon: Icons.phone_android,
                label: 'Marque\ndu téléphone',
                color: colorScheme.secondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _floorMark({
    required IconData icon,
    required String label,
    required Color color,
  }) =>
      Column(
        children: [
          Icon(icon, size: 32, color: color),
          const SizedBox(height: 6),
          Text(label, textAlign: TextAlign.center),
        ],
      );

  TextStyle? textDistanceStyle(BuildContext context) =>
      Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.primary,
          );

  Widget _instruction(
    BuildContext context, {
    required IconData icon,
    required String text,
  }) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(child: Text(text)),
          ],
        ),
      );
}
