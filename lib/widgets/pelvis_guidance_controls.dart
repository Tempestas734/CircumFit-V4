import 'package:flutter/material.dart';

import '../utils/pelvis_guidance.dart';

class PelvisGuidanceStatus extends StatelessWidget {
  const PelvisGuidanceStatus({
    super.key,
    required this.guidance,
    required this.manualConfirmed,
    required this.showManualConfirmation,
    required this.onConfirmManual,
    required this.onCancelManual,
  });

  final PelvisGuidance? guidance;
  final bool manualConfirmed;
  final bool showManualConfirmation;
  final VoidCallback onConfirmManual;
  final VoidCallback onCancelManual;

  String get _message {
    if (manualConfirmed) return 'Alignement du bassin confirmé manuellement.';
    if (guidance == PelvisGuidance.raisePhone) return 'Montez le téléphone.';
    if (guidance == PelvisGuidance.lowerPhone) return 'Descendez le téléphone.';
    if (guidance == PelvisGuidance.aligned) return 'Bonne hauteur.';
    if (showManualConfirmation) {
      return 'Bassin non détecté : vérifiez la ligne manuellement.';
    }
    return 'Détection du bassin en cours…';
  }

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(
            _message,
            key: const Key('pelvis_guidance_message'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: guidance == PelvisGuidance.aligned || manualConfirmed
                  ? Colors.lightGreenAccent
                  : Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (showManualConfirmation)
            TextButton(
              key: const Key('manual_alignment_confirm'),
              onPressed: onConfirmManual,
              child: const Text(
                'Confirmer le cadrage et l’alignement manuellement',
                style: TextStyle(color: Colors.white),
              ),
            )
          else if (manualConfirmed)
            TextButton(
              key: const Key('manual_alignment_cancel'),
              onPressed: onCancelManual,
              child: const Text(
                'Revenir au guidage automatique',
                style: TextStyle(color: Colors.white70),
              ),
            ),
        ],
      );
}

class GuidedCaptureButton extends StatelessWidget {
  const GuidedCaptureButton({
    super.key,
    required this.isEnabled,
    required this.isCapturing,
    required this.onCapture,
  });

  final bool isEnabled;
  final bool isCapturing;
  final VoidCallback onCapture;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 68,
        height: 68,
        child: FloatingActionButton(
          key: const Key('capture_photo_button'),
          heroTag: 'guided-camera-capture',
          onPressed: isEnabled ? onCapture : null,
          backgroundColor: Colors.white,
          foregroundColor: Colors.blue,
          disabledElevation: 0,
          tooltip: 'Take photo',
          child: isCapturing
              ? const CircularProgressIndicator()
              : const Icon(Icons.camera_alt, size: 34),
        ),
      );
}
