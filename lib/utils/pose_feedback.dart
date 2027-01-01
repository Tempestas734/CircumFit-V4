import 'dart:ui';

import 'pose_types.dart';

class PoseFeedback {
  const PoseFeedback({required this.isReady, required this.message});

  final bool isReady;
  final String? message;

  static const _minimumConfidence = 0.35;

  /// Margin around the guide, as a fraction of its size: a wrist or an ankle
  /// slightly outside the silhouette no longer blocks the photo.
  static const guideMarginRatio = 0.08;

  static PoseFeedback evaluate({
    required PoseEstimate pose,
    required Rect guideRect,
  }) {
    const groups = <_LandmarkGroup>[
      _LandmarkGroup('épaules', [5, 6]),
      _LandmarkGroup('mains', [9, 10]),
      _LandmarkGroup('pieds', [15, 16]),
    ];
    final tolerantRect = Rect.fromLTRB(
      guideRect.left - guideRect.width * guideMarginRatio,
      guideRect.top - guideRect.height * guideMarginRatio,
      guideRect.right + guideRect.width * guideMarginRatio,
      guideRect.bottom + guideRect.height * guideMarginRatio,
    );
    final problems = <String>[];
    var detectedGroups = 0;

    for (final group in groups) {
      final visiblePoints = group.indices
          .map((index) => pose.keypoints[index])
          .where(
            (point) =>
                point.confidence >= _minimumConfidence &&
                point.x.isFinite &&
                point.y.isFinite,
          )
          .toList(growable: false);
      if (visiblePoints.isEmpty) continue;

      detectedGroups++;
      if (visiblePoints.any(
        (point) =>
            point.x < tolerantRect.left ||
            point.x > tolerantRect.right ||
            point.y < tolerantRect.top ||
            point.y > tolerantRect.bottom,
      )) {
        problems.add(group.label);
      }
    }

    if (detectedGroups == 0) {
      return const PoseFeedback(
        isReady: false,
        message:
            'Les épaules, les mains et les pieds ne sont pas détectés. Placez-vous dans la silhouette.',
      );
    }
    if (problems.isNotEmpty) {
      return PoseFeedback(
        isReady: false,
        message: 'Gardez les ${problems.join(', ')} dans la silhouette.',
      );
    }
    if (detectedGroups < groups.length) {
      final missing = groups
          .where(
            (group) => !group.indices.any(
              (index) => pose.keypoints[index].confidence >= _minimumConfidence,
            ),
          )
          .map((group) => group.label)
          .toList(growable: false);
      return PoseFeedback(
        isReady: false,
        message: 'Gardez les ${missing.join(', ')} visibles.',
      );
    }

    return const PoseFeedback(
      isReady: true,
      message: 'Bonne position : épaules, mains et pieds sont visibles.',
    );
  }
}

class _LandmarkGroup {
  const _LandmarkGroup(this.label, this.indices);

  final String label;
  final List<int> indices;
}
