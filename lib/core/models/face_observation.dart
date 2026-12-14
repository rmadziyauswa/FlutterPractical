/// Normalized rectangle in upright image space, with the origin at the top left.
class NormRect {
  const NormRect({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });

  final double left;
  final double top;
  final double width;
  final double height;

  double get centerX => left + width / 2;
  double get centerY => top + height / 2;

  bool get isWithinFrame =>
      width > 0 &&
      height > 0 &&
      left >= -0.05 &&
      top >= -0.05 &&
      left + width <= 1.05 &&
      top + height <= 1.05;
}

/// On-device face measurement used by the liveness state machine.
///
/// This is not an identity template. It is discarded with the camera frame.
class FaceObservation {
  const FaceObservation({
    this.bounds,
    this.yawDegrees,
    this.pitchDegrees,
    this.rollDegrees,
    this.leftEyeOpenProbability,
    this.rightEyeOpenProbability,
    this.smilingProbability,
    this.trackingId,
    this.brightness,
  });

  final NormRect? bounds;

  /// Positive when the person turns their head toward their own right.
  final double? yawDegrees;
  final double? pitchDegrees;
  final double? rollDegrees;
  final double? leftEyeOpenProbability;
  final double? rightEyeOpenProbability;
  final double? smilingProbability;
  final int? trackingId;

  /// Average luminance from 0 to 1 when a real frame measurement exists.
  final double? brightness;

  factory FaceObservation.centered({
    double yaw = 0,
    double pitch = 0,
    double roll = 0,
    double? leftEye = 0.92,
    double? rightEye = 0.92,
    double? smile = 0.04,
    double brightness = 0.62,
    double width = 0.42,
    int? trackingId = 1,
  }) {
    return FaceObservation(
      bounds: NormRect(
        left: 0.5 - width / 2,
        top: 0.24,
        width: width,
        height: width * 1.2,
      ),
      yawDegrees: yaw,
      pitchDegrees: pitch,
      rollDegrees: roll,
      leftEyeOpenProbability: leftEye,
      rightEyeOpenProbability: rightEye,
      smilingProbability: smile,
      trackingId: trackingId,
      brightness: brightness,
    );
  }
}

enum LivenessChallengeKind { align, blink, turnLeft, turnRight, smile }

enum LivenessSessionStatus { inProgress, succeeded, failed, cancelled }

enum LivenessFailure { timeout, interrupted }

enum FaceFrameTone { noFace, outside, aligned, inProgress, completed, warning }

enum BlinkPhase { needOpen, needClosed, needReopen }

class LivenessThresholds {
  const LivenessThresholds({
    this.minFaceWidth = 0.28,
    this.maxFaceWidth = 0.75,
    this.maxCenterOffsetX = 0.18,
    this.maxCenterOffsetY = 0.2,
    this.targetCenterY = 0.48,
    this.straightAngle = 12,
    this.turnAngle = 18,
    this.eyesOpen = 0.6,
    this.eyesClosed = 0.35,
    this.smileProbability = 0.62,
    this.stableFrames = 3,
    this.blinkStableFrames = 2,
    this.minBrightness = 0.18,
    this.challengeTimeout = const Duration(seconds: 12),
    this.alignTimeout = const Duration(seconds: 20),
  });

  final double minFaceWidth;
  final double maxFaceWidth;
  final double maxCenterOffsetX;
  final double maxCenterOffsetY;
  final double targetCenterY;
  final double straightAngle;
  final double turnAngle;
  final double eyesOpen;
  final double eyesClosed;
  final double smileProbability;
  final int stableFrames;
  final int blinkStableFrames;
  final double minBrightness;
  final Duration challengeTimeout;
  final Duration alignTimeout;

  Duration timeoutFor(LivenessChallengeKind kind) =>
      kind == LivenessChallengeKind.align ? alignTimeout : challengeTimeout;
}

class LivenessState {
  const LivenessState({
    required this.sequence,
    required this.index,
    required this.status,
    required this.failure,
    required this.guidance,
    required this.detail,
    required this.tone,
    required this.stableCount,
    required this.blinkPhase,
    required this.challengeStartedAt,
    required this.thresholds,
  });

  final List<LivenessChallengeKind> sequence;
  final int index;
  final LivenessSessionStatus status;
  final LivenessFailure? failure;
  final String guidance;
  final String? detail;
  final FaceFrameTone tone;
  final int stableCount;
  final BlinkPhase blinkPhase;
  final DateTime? challengeStartedAt;
  final LivenessThresholds thresholds;

  LivenessChallengeKind get current =>
      sequence[index.clamp(0, sequence.length - 1)];

  double get progress => sequence.isEmpty
      ? 0
      : (status == LivenessSessionStatus.succeeded ? sequence.length : index) /
            sequence.length;

  factory LivenessState.initial({
    required List<LivenessChallengeKind> sequence,
    LivenessThresholds thresholds = const LivenessThresholds(),
  }) {
    return LivenessState(
      sequence: List.unmodifiable(sequence),
      index: 0,
      status: LivenessSessionStatus.inProgress,
      failure: null,
      guidance: 'Position your face within the frame.',
      detail: null,
      tone: FaceFrameTone.noFace,
      stableCount: 0,
      blinkPhase: BlinkPhase.needOpen,
      challengeStartedAt: null,
      thresholds: thresholds,
    );
  }

  LivenessState copyWith({
    List<LivenessChallengeKind>? sequence,
    int? index,
    LivenessSessionStatus? status,
    LivenessFailure? failure,
    bool clearFailure = false,
    String? guidance,
    String? detail,
    bool clearDetail = false,
    FaceFrameTone? tone,
    int? stableCount,
    BlinkPhase? blinkPhase,
    DateTime? challengeStartedAt,
    bool clearStarted = false,
    LivenessThresholds? thresholds,
  }) {
    return LivenessState(
      sequence: sequence ?? this.sequence,
      index: index ?? this.index,
      status: status ?? this.status,
      failure: clearFailure ? null : (failure ?? this.failure),
      guidance: guidance ?? this.guidance,
      detail: clearDetail ? null : (detail ?? this.detail),
      tone: tone ?? this.tone,
      stableCount: stableCount ?? this.stableCount,
      blinkPhase: blinkPhase ?? this.blinkPhase,
      challengeStartedAt: clearStarted
          ? null
          : (challengeStartedAt ?? this.challengeStartedAt),
      thresholds: thresholds ?? this.thresholds,
    );
  }
}
