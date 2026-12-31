import 'package:circumfit_v3/utils/pelvis_guidance.dart';
import 'package:circumfit_v3/widgets/guide_overlay.dart';
import 'package:circumfit_v3/widgets/pelvis_guidance_controls.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('overlay paints the alignment line inside the capture frame',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 320,
            height: 640,
            child: GuideOverlay(
              frameWidthRatio: 0.66,
              frameHeightRatio: 0.62,
              hintText: 'Cadrage',
              isLevel: true,
              pelvisGuidance: PelvisGuidance.aligned,
            ),
          ),
        ),
      ),
    );

    expect(find.byType(CustomPaint), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'shows guidance messages and enables capture after manual confirm',
      (tester) async {
    var manualConfirmed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              final canCapture = canCaptureWithPelvisGuidance(
                manuallyConfirmed: manualConfirmed,
                supportsLivePose: true,
                detectionFailed: true,
                poseDetectionReady: false,
                poseInFrame: false,
                heightAligned: false,
              );
              return Column(
                children: [
                  PelvisGuidanceStatus(
                    guidance: null,
                    manualConfirmed: manualConfirmed,
                    showManualConfirmation: !manualConfirmed,
                    onConfirmManual: () =>
                        setState(() => manualConfirmed = true),
                    onCancelManual: () =>
                        setState(() => manualConfirmed = false),
                  ),
                  GuidedCaptureButton(
                    isEnabled: canCapture,
                    isCapturing: false,
                    onCapture: () {},
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );

    expect(find.text('Bassin non détecté : vérifiez la ligne manuellement.'),
        findsOneWidget);
    expect(
      tester
          .widget<FloatingActionButton>(
            find.byKey(const Key('capture_photo_button')),
          )
          .onPressed,
      isNull,
    );
    await tester.tap(find.byKey(const Key('manual_alignment_confirm')));
    await tester.pump();

    expect(
      find.text('Alignement du bassin confirmé manuellement.'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<FloatingActionButton>(
            find.byKey(const Key('capture_photo_button')),
          )
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('renders automatic raise, lower and aligned instructions',
      (tester) async {
    for (final entry in {
      PelvisGuidance.raisePhone: 'Montez le téléphone.',
      PelvisGuidance.lowerPhone: 'Descendez le téléphone.',
      PelvisGuidance.aligned: 'Bonne hauteur.',
    }.entries) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PelvisGuidanceStatus(
              guidance: entry.key,
              manualConfirmed: false,
              showManualConfirmation: false,
              onConfirmManual: () {},
              onCancelManual: () {},
            ),
          ),
        ),
      );
      expect(find.text(entry.value), findsOneWidget);
    }
  });
}
