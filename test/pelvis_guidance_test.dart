import 'dart:ui';

import 'package:circumfit_v3/utils/pelvis_guidance.dart';
import 'package:circumfit_v3/utils/pose_types.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('pelvis guidance', () {
    test(
        'capture requires automatic framing and aligned height or confirmation',
        () {
      expect(
        canCaptureWithPelvisGuidance(
          manuallyConfirmed: false,
          supportsLivePose: true,
          detectionFailed: false,
          poseDetectionReady: true,
          poseInFrame: true,
          heightAligned: false,
        ),
        isFalse,
      );
      expect(
        canCaptureWithPelvisGuidance(
          manuallyConfirmed: false,
          supportsLivePose: true,
          detectionFailed: false,
          poseDetectionReady: true,
          poseInFrame: true,
          heightAligned: true,
        ),
        isTrue,
      );
      expect(
        canCaptureWithPelvisGuidance(
          manuallyConfirmed: true,
          supportsLivePose: false,
          detectionFailed: true,
          poseDetectionReady: false,
          poseInFrame: false,
          heightAligned: false,
        ),
        isTrue,
      );
    });

    test('requests raising the phone when the pelvis is above the line', () {
      expect(
        evaluatePelvisGuidance(pelvisYInCrop: 0.42),
        PelvisGuidance.raisePhone,
      );
    });

    test('requests lowering the phone when the pelvis is below the line', () {
      expect(
        evaluatePelvisGuidance(pelvisYInCrop: 0.58),
        PelvisGuidance.lowerPhone,
      );
    });

    test('includes both exact tolerance boundaries', () {
      expect(
        evaluatePelvisGuidance(
            pelvisYInCrop: 0.5 - pelvisAlignmentToleranceRatio),
        PelvisGuidance.aligned,
      );
      expect(
        evaluatePelvisGuidance(
            pelvisYInCrop: 0.5 + pelvisAlignmentToleranceRatio),
        PelvisGuidance.aligned,
      );
    });

    test('uses the reliable hip when the other is missing or weak', () {
      final pose = _pose({
        11: const PoseKeypoint(x: 0.2, y: 0.4, confidence: 0.9),
        12: const PoseKeypoint(x: 0.8, y: 0.6, confidence: 0.2),
      });
      expect(estimatePelvisPoint(pose), const Offset(0.2, 0.4));
      expect(estimatePelvisPoint(_pose({})), isNull);
    });

    test('averages both reliable hips', () {
      final pose = _pose({
        11: const PoseKeypoint(x: 0.3, y: 0.4, confidence: 0.8),
        12: const PoseKeypoint(x: 0.7, y: 0.6, confidence: 0.9),
      });
      expect(estimatePelvisPoint(pose), const Offset(0.5, 0.5));
    });

    test('requires stable consecutive readings before reporting guidance', () {
      final smoother = PelvisGuidanceSmoother(requiredConsecutiveReadings: 3);
      expect(smoother.add(PelvisGuidance.aligned), isNull);
      expect(smoother.add(PelvisGuidance.raisePhone), isNull);
      expect(smoother.add(PelvisGuidance.raisePhone), isNull);
      expect(
          smoother.add(PelvisGuidance.raisePhone), PelvisGuidance.raisePhone);
      expect(smoother.isStable, isTrue);
      expect(smoother.add(null), isNull);
      expect(smoother.isStable, isFalse);
    });
  });

  group('guidance coordinate transforms', () {
    const imageSize = Size(400, 800);
    const viewport = Size(300, 500);
    const crop = Rect.fromLTWH(20, 50, 260, 400);

    test('maps across cover ratios and crop coordinates', () {
      final point = GuidanceCoordinates.normalizedImagePointToCrop(
        point: const Offset(0.5, 0.5),
        imageSize: imageSize,
        viewportSize: viewport,
        cropRect: crop,
      );
      expect(point, isNotNull);
      expect(point!.dx, closeTo(0.5, 0.001));
      expect(point.dy, closeTo(0.5, 0.001));

      final widePoint = GuidanceCoordinates.normalizedImagePointToViewport(
        point: const Offset(0, 0.5),
        imageSize: const Size(800, 400),
        viewportSize: viewport,
      );
      expect(widePoint, isNotNull);
      expect(widePoint!.dx, lessThan(0));
    });

    test('maps supported rotations and front-camera mirroring', () {
      final clockwise = GuidanceCoordinates.normalizedImagePointToViewport(
        point: const Offset(0.2, 0.3),
        imageSize: imageSize,
        viewportSize: viewport,
        rotationDegrees: 90,
      );
      final mirrored = GuidanceCoordinates.normalizedImagePointToViewport(
        point: const Offset(0.2, 0.3),
        imageSize: imageSize,
        viewportSize: viewport,
        mirrorHorizontally: true,
      );
      final halfTurn = GuidanceCoordinates.normalizedImagePointToViewport(
        point: const Offset(0.2, 0.3),
        imageSize: imageSize,
        viewportSize: viewport,
        rotationDegrees: 180,
      );
      expect(clockwise, isNotNull);
      expect(mirrored, isNotNull);
      expect(halfTurn, isNotNull);
      expect(clockwise, const Offset(350, 100));
      expect(mirrored, const Offset(240, 130));
      expect(halfTurn, const Offset(240, 370));
      final counterClockwise =
          GuidanceCoordinates.normalizedImagePointToViewport(
        point: const Offset(0.2, 0.3),
        imageSize: imageSize,
        viewportSize: viewport,
        rotationDegrees: 270,
      );
      expect(counterClockwise, const Offset(-50, 400));
    });
  });
}

PoseEstimate _pose(Map<int, PoseKeypoint> overrides) => PoseEstimate([
      for (var index = 0; index < 17; index++)
        overrides[index] ?? const PoseKeypoint(x: 0.5, y: 0.5, confidence: 0),
    ]);
