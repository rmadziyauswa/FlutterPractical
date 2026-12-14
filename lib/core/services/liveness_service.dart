/// Source of facial observations for the movement demonstration.
///
/// Implementations must not upload frames or build a biometric template.
abstract class LivenessService {
  bool get usesCamera;

  String get modeLabel;
}

class SimulatedLivenessService implements LivenessService {
  const SimulatedLivenessService();

  @override
  bool get usesCamera => false;

  @override
  String get modeLabel => 'Simulated facial check';
}

class CameraLivenessService implements LivenessService {
  const CameraLivenessService();

  @override
  bool get usesCamera => true;

  @override
  String get modeLabel => 'On-device camera demonstration';
}
