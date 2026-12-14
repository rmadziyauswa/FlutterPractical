import '../core/models/face_observation.dart';

enum SimulatedCameraBehavior { success, noFace, multipleFaces, unsatisfied }

/// Produces deterministic face observations for the same state machine used
/// by the camera path. This never claims that a physical camera was used.
class SimulatedObservationSource {
  SimulatedObservationSource({this.behavior = SimulatedCameraBehavior.success});

  SimulatedCameraBehavior behavior;
  LivenessChallengeKind? _kind;
  int _frame = 0;

  List<FaceObservation> next(LivenessChallengeKind kind) {
    if (_kind != kind) {
      _kind = kind;
      _frame = 0;
    }
    _frame += 1;
    switch (behavior) {
      case SimulatedCameraBehavior.noFace:
        return const [];
      case SimulatedCameraBehavior.multipleFaces:
        return [
          FaceObservation.centered(),
          FaceObservation.centered(trackingId: 2),
        ];
      case SimulatedCameraBehavior.unsatisfied:
        return [
          FaceObservation.centered(
            width: 0.12,
            yaw: 0,
            smile: 0.01,
            leftEye: 0.9,
            rightEye: 0.9,
          ),
        ];
      case SimulatedCameraBehavior.success:
        return [_success(kind, _frame)];
    }
  }

  FaceObservation _success(LivenessChallengeKind kind, int frame) {
    return switch (kind) {
      LivenessChallengeKind.align => FaceObservation.centered(),
      LivenessChallengeKind.blink => FaceObservation.centered(
        leftEye: frame >= 4 && frame <= 5 ? 0.05 : 0.95,
        rightEye: frame >= 4 && frame <= 5 ? 0.05 : 0.95,
      ),
      LivenessChallengeKind.turnLeft => FaceObservation.centered(yaw: -24),
      LivenessChallengeKind.turnRight => FaceObservation.centered(yaw: 24),
      LivenessChallengeKind.smile => FaceObservation.centered(smile: 0.92),
    };
  }
}
