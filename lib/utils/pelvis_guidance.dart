import 'dart:math' as math;
import 'dart:ui';

import 'pose_types.dart';

const double minimumHipConfidence = 0.35;

/// Provisional 7% tolerance within the saved crop (3% was too strict in
/// Android tests on 01/01/2027); validate with professionals.
const double pelvisAlignmentToleranceRatio = 0.07;

// PoseNet's COCO keypoint order assigns indices 11 and 12 to the hips.
const int _leftHipIndex = 11;
const int _rightHipIndex = 12;

enum PelvisGuidance { raisePhone, lowerPhone, aligned }

bool canCaptureWithPelvisGuidance({
  required bool manuallyConfirmed,
  required bool supportsLivePose,
  required bool detectionFailed,
  required bool poseDetectionReady,
  required bool poseInFrame,
  required bool heightAligned,
}) =>
    manuallyConfirmed ||
    (supportsLivePose &&
        !detectionFailed &&
        poseDetectionReady &&
        poseInFrame &&
        heightAligned);

class GuidanceCoordinates {
  const GuidanceCoordinates._();

  static Offset? normalizedImagePointToViewport({
    required Offset point,
    required Size imageSize,
    required Size viewportSize,
    int rotationDegrees = 0,
    bool mirrorHorizontally = false,
  }) {
    if (!_isFinitePoint(point) ||
        !_isValidSize(imageSize) ||
        !_isValidSize(viewportSize)) {
      return null;
    }
    if (![0, 90, 180, 270].contains(rotationDegrees)) {
      throw ArgumentError.value(rotationDegrees, 'rotationDegrees');
    }

    var normalized = point;
    var orientedSize = imageSize;
    switch (rotationDegrees) {
      case 90:
        normalized = Offset(1 - normalized.dy, normalized.dx);
        orientedSize = Size(imageSize.height, imageSize.width);
        break;
      case 180:
        normalized = Offset(1 - normalized.dx, 1 - normalized.dy);
        break;
      case 270:
        normalized = Offset(normalized.dy, 1 - normalized.dx);
        orientedSize = Size(imageSize.height, imageSize.width);
        break;
    }
    if (mirrorHorizontally) {
      normalized = Offset(1 - normalized.dx, normalized.dy);
    }

    final scale = math.max(
      viewportSize.width / orientedSize.width,
      viewportSize.height / orientedSize.height,
    );
    final displayedWidth = orientedSize.width * scale;
    final displayedHeight = orientedSize.height * scale;
    final offsetX = (viewportSize.width - displayedWidth) / 2;
    final offsetY = (viewportSize.height - displayedHeight) / 2;
    return Offset(
      offsetX + normalized.dx * displayedWidth,
      offsetY + normalized.dy * displayedHeight,
    );
  }

  static Offset? viewportPointToCrop({
    required Offset point,
    required Size viewportSize,
    required Rect cropRect,
  }) {
    if (!_isFinitePoint(point) ||
        !_isValidSize(viewportSize) ||
        !_isValidRect(cropRect)) {
      return null;
    }
    return Offset(
      (point.dx - cropRect.left) / cropRect.width,
      (point.dy - cropRect.top) / cropRect.height,
    );
  }

  static Offset? normalizedImagePointToCrop({
    required Offset point,
    required Size imageSize,
    required Size viewportSize,
    required Rect cropRect,
    int rotationDegrees = 0,
    bool mirrorHorizontally = false,
  }) {
    final viewportPoint = normalizedImagePointToViewport(
      point: point,
      imageSize: imageSize,
      viewportSize: viewportSize,
      rotationDegrees: rotationDegrees,
      mirrorHorizontally: mirrorHorizontally,
    );
    if (viewportPoint == null) return null;
    return viewportPointToCrop(
      point: viewportPoint,
      viewportSize: viewportSize,
      cropRect: cropRect,
    );
  }

  static bool _isFinitePoint(Offset point) =>
      point.dx.isFinite && point.dy.isFinite;

  static bool _isValidSize(Size size) =>
      size.width.isFinite &&
      size.height.isFinite &&
      size.width > 0 &&
      size.height > 0;

  static bool _isValidRect(Rect rect) =>
      rect.left.isFinite &&
      rect.top.isFinite &&
      rect.width.isFinite &&
      rect.height.isFinite &&
      rect.width > 0 &&
      rect.height > 0;
}

Offset? estimatePelvisPoint(PoseEstimate pose) {
  if (pose.keypoints.length <= _rightHipIndex) return null;
  final hips = [
    pose.keypoints[_leftHipIndex],
    pose.keypoints[_rightHipIndex],
  ].where(
    (point) =>
        point.confidence >= minimumHipConfidence &&
        point.x.isFinite &&
        point.y.isFinite,
  );
  final reliable = hips.toList(growable: false);
  if (reliable.isEmpty) return null;
  final averageX = reliable.fold<double>(0, (total, point) => total + point.x) /
      reliable.length;
  final averageY = reliable.fold<double>(0, (total, point) => total + point.y) /
      reliable.length;
  return Offset(averageX, averageY);
}

PelvisGuidance evaluatePelvisGuidance({
  required double pelvisYInCrop,
  double toleranceRatio = pelvisAlignmentToleranceRatio,
}) {
  if (!pelvisYInCrop.isFinite ||
      !toleranceRatio.isFinite ||
      toleranceRatio < 0 ||
      toleranceRatio >= 0.5) {
    throw ArgumentError('Invalid pelvis guidance coordinates or tolerance.');
  }
  final lineY = 0.5;
  if (pelvisYInCrop < lineY - toleranceRatio) {
    return PelvisGuidance.raisePhone;
  }
  if (pelvisYInCrop > lineY + toleranceRatio) {
    return PelvisGuidance.lowerPhone;
  }
  return PelvisGuidance.aligned;
}

class PelvisGuidanceSmoother {
  PelvisGuidanceSmoother({this.requiredConsecutiveReadings = 3})
      : assert(requiredConsecutiveReadings > 0);

  final int requiredConsecutiveReadings;
  PelvisGuidance? _candidate;
  int _consecutiveReadings = 0;

  bool get isStable => _consecutiveReadings >= requiredConsecutiveReadings;

  void reset() {
    _candidate = null;
    _consecutiveReadings = 0;
  }

  PelvisGuidance? add(PelvisGuidance? guidance) {
    if (guidance == null) {
      _candidate = null;
      _consecutiveReadings = 0;
      return null;
    }
    if (guidance == _candidate) {
      _consecutiveReadings++;
    } else {
      _candidate = guidance;
      _consecutiveReadings = 1;
    }
    return isStable ? guidance : null;
  }
}
