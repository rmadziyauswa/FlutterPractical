import '../core/models/face_observation.dart';

class LivenessMachine {
  const LivenessMachine._();

  static LivenessState reduce(
    LivenessState state,
    List<FaceObservation> faces,
    DateTime now,
  ) {
    if (state.status != LivenessSessionStatus.inProgress) return state;
    final started = state.challengeStartedAt ?? now;
    final timed =
        now.difference(started) > state.thresholds.timeoutFor(state.current);
    if (timed) {
      return state.copyWith(
        status: LivenessSessionStatus.failed,
        failure: LivenessFailure.timeout,
        guidance: 'The challenge timed out.',
        detail: 'You can retry the facial movement demonstration.',
        tone: FaceFrameTone.warning,
        challengeStartedAt: started,
      );
    }

    if (faces.isEmpty) {
      return state.copyWith(
        guidance: 'Position your face within the frame.',
        detail: null,
        clearDetail: true,
        tone: FaceFrameTone.noFace,
        stableCount: 0,
        blinkPhase: BlinkPhase.needOpen,
        challengeStartedAt: started,
      );
    }
    if (faces.length > 1) {
      return state.copyWith(
        guidance: 'Only one face should be visible.',
        detail: null,
        clearDetail: true,
        tone: FaceFrameTone.warning,
        stableCount: 0,
        blinkPhase: BlinkPhase.needOpen,
        challengeStartedAt: started,
      );
    }

    final face = faces.first;
    final positioning = _positioning(
      face,
      state.thresholds,
      requireStraight:
          state.current != LivenessChallengeKind.turnLeft &&
          state.current != LivenessChallengeKind.turnRight,
    );
    if (positioning != null && state.current == LivenessChallengeKind.align) {
      return state.copyWith(
        guidance: positioning,
        detail: null,
        clearDetail: true,
        tone: FaceFrameTone.outside,
        stableCount: 0,
        challengeStartedAt: started,
      );
    }
    if (positioning == 'Improve lighting.' ||
        (positioning != null &&
            state.current != LivenessChallengeKind.turnLeft &&
            state.current != LivenessChallengeKind.turnRight)) {
      return state.copyWith(
        guidance: positioning!,
        clearDetail: true,
        tone: FaceFrameTone.outside,
        stableCount: 0,
        challengeStartedAt: started,
      );
    }

    final working = state.copyWith(challengeStartedAt: started);
    return switch (working.current) {
      LivenessChallengeKind.align => _hold(
        working,
        guidance: 'Hold still.',
        tone: FaceFrameTone.aligned,
        now: now,
      ),
      LivenessChallengeKind.blink => _blink(working, face, now),
      LivenessChallengeKind.turnLeft => _turn(
        working,
        face,
        negative: true,
        now: now,
      ),
      LivenessChallengeKind.turnRight => _turn(
        working,
        face,
        negative: false,
        now: now,
      ),
      LivenessChallengeKind.smile => _smile(working, face, now),
    };
  }

  static LivenessState cancel(LivenessState state) {
    if (state.status != LivenessSessionStatus.inProgress) return state;
    return state.copyWith(
      status: LivenessSessionStatus.cancelled,
      failure: LivenessFailure.interrupted,
      guidance: 'Facial check cancelled.',
      tone: FaceFrameTone.warning,
    );
  }

  static LivenessState retryCurrent(LivenessState state) {
    if (state.status == LivenessSessionStatus.succeeded) return state;
    return state.copyWith(
      status: LivenessSessionStatus.inProgress,
      clearFailure: true,
      stableCount: 0,
      blinkPhase: BlinkPhase.needOpen,
      clearStarted: true,
      guidance: _prompt(state.current),
      clearDetail: true,
      tone: FaceFrameTone.noFace,
    );
  }

  static String? _positioning(
    FaceObservation face,
    LivenessThresholds thresholds, {
    required bool requireStraight,
  }) {
    if (face.brightness != null &&
        face.brightness! < thresholds.minBrightness) {
      return 'Improve lighting.';
    }
    final bounds = face.bounds;
    if (bounds == null) return 'Centre your face.';
    if ((bounds.centerX - 0.5).abs() > thresholds.maxCenterOffsetX ||
        (bounds.centerY - thresholds.targetCenterY).abs() >
            thresholds.maxCenterOffsetY) {
      return 'Centre your face.';
    }
    if (bounds.width < thresholds.minFaceWidth) return 'Move slightly closer.';
    if (bounds.width > thresholds.maxFaceWidth) {
      return 'Move slightly farther away.';
    }
    if (requireStraight) {
      final yaw = face.yawDegrees ?? 0;
      final pitch = face.pitchDegrees ?? 0;
      if (yaw.abs() > thresholds.straightAngle ||
          pitch.abs() > thresholds.straightAngle) {
        return 'Look straight ahead.';
      }
    }
    return null;
  }

  static LivenessState _hold(
    LivenessState state, {
    required String guidance,
    required FaceFrameTone tone,
    required DateTime now,
  }) {
    final count = state.stableCount + 1;
    if (count >= state.thresholds.stableFrames) {
      return _advance(state, now, tone: FaceFrameTone.completed);
    }
    return state.copyWith(
      guidance: guidance,
      clearDetail: true,
      tone: tone,
      stableCount: count,
    );
  }

  static LivenessState _blink(
    LivenessState state,
    FaceObservation face,
    DateTime now,
  ) {
    final left = face.leftEyeOpenProbability;
    final right = face.rightEyeOpenProbability;
    if (left == null || right == null) {
      return state.copyWith(
        guidance: 'Blink naturally.',
        detail: 'Eye position is not available on this frame.',
        tone: FaceFrameTone.inProgress,
        stableCount: 0,
      );
    }
    final open =
        left >= state.thresholds.eyesOpen && right >= state.thresholds.eyesOpen;
    final closed =
        left <= state.thresholds.eyesClosed &&
        right <= state.thresholds.eyesClosed;
    final needed = state.thresholds.blinkStableFrames;

    switch (state.blinkPhase) {
      case BlinkPhase.needOpen:
        if (!open) {
          return state.copyWith(
            guidance: 'Look straight ahead.',
            clearDetail: true,
            tone: FaceFrameTone.inProgress,
            stableCount: 0,
          );
        }
        final count = state.stableCount + 1;
        if (count >= needed) {
          return state.copyWith(
            guidance: 'Blink naturally.',
            clearDetail: true,
            tone: FaceFrameTone.inProgress,
            stableCount: 0,
            blinkPhase: BlinkPhase.needClosed,
          );
        }
        return state.copyWith(
          guidance: 'Look straight ahead.',
          tone: FaceFrameTone.aligned,
          stableCount: count,
        );
      case BlinkPhase.needClosed:
        if (!closed) {
          return state.copyWith(
            guidance: 'Blink naturally.',
            clearDetail: true,
            tone: FaceFrameTone.inProgress,
            stableCount: 0,
          );
        }
        final count = state.stableCount + 1;
        if (count >= needed) {
          return state.copyWith(
            guidance: 'Blink naturally.',
            tone: FaceFrameTone.inProgress,
            stableCount: 0,
            blinkPhase: BlinkPhase.needReopen,
          );
        }
        return state.copyWith(
          guidance: 'Blink naturally.',
          tone: FaceFrameTone.inProgress,
          stableCount: count,
        );
      case BlinkPhase.needReopen:
        if (!open) {
          return state.copyWith(
            guidance: 'Blink naturally.',
            tone: FaceFrameTone.inProgress,
            stableCount: 0,
          );
        }
        final count = state.stableCount + 1;
        if (count >= needed) return _advance(state, now);
        return state.copyWith(
          guidance: 'Blink naturally.',
          tone: FaceFrameTone.inProgress,
          stableCount: count,
        );
    }
  }

  static LivenessState _turn(
    LivenessState state,
    FaceObservation face, {
    required bool negative,
    required DateTime now,
  }) {
    final yaw = face.yawDegrees;
    final direction = negative ? 'left' : 'right';
    if (yaw == null) {
      return state.copyWith(
        guidance: 'Turn your head slightly to the $direction.',
        detail: 'Head angle is not available on this frame.',
        tone: FaceFrameTone.inProgress,
        stableCount: 0,
      );
    }
    final reached = negative
        ? yaw <= -state.thresholds.turnAngle
        : yaw >= state.thresholds.turnAngle;
    if (!reached) {
      return state.copyWith(
        guidance: 'Turn your head slightly to the $direction.',
        clearDetail: true,
        tone: FaceFrameTone.inProgress,
        stableCount: 0,
      );
    }
    return _hold(
      state,
      guidance: 'Hold still.',
      tone: FaceFrameTone.inProgress,
      now: now,
    );
  }

  static LivenessState _smile(
    LivenessState state,
    FaceObservation face,
    DateTime now,
  ) {
    final smile = face.smilingProbability;
    if (smile == null) {
      return state.copyWith(
        guidance: 'Smile.',
        detail: 'Expression tracking is not available on this frame.',
        tone: FaceFrameTone.inProgress,
        stableCount: 0,
      );
    }
    if (smile < state.thresholds.smileProbability) {
      return state.copyWith(
        guidance: 'Smile.',
        clearDetail: true,
        tone: FaceFrameTone.inProgress,
        stableCount: 0,
      );
    }
    return _hold(
      state,
      guidance: 'Hold still.',
      tone: FaceFrameTone.inProgress,
      now: now,
    );
  }

  static LivenessState _advance(
    LivenessState state,
    DateTime now, {
    FaceFrameTone tone = FaceFrameTone.completed,
  }) {
    final next = state.index + 1;
    if (next >= state.sequence.length) {
      return state.copyWith(
        index: state.sequence.length - 1,
        status: LivenessSessionStatus.succeeded,
        guidance: 'Facial movements completed.',
        clearDetail: true,
        tone: FaceFrameTone.completed,
        stableCount: 0,
      );
    }
    final kind = state.sequence[next];
    return state.copyWith(
      index: next,
      guidance: _prompt(kind),
      clearDetail: true,
      tone: tone,
      stableCount: 0,
      blinkPhase: BlinkPhase.needOpen,
      challengeStartedAt: now,
    );
  }

  static String _prompt(LivenessChallengeKind kind) {
    return switch (kind) {
      LivenessChallengeKind.align => 'Position your face within the frame.',
      LivenessChallengeKind.blink => 'Blink naturally.',
      LivenessChallengeKind.turnLeft => 'Turn your head slightly to the left.',
      LivenessChallengeKind.turnRight =>
        'Turn your head slightly to the right.',
      LivenessChallengeKind.smile => 'Smile.',
    };
  }
}
