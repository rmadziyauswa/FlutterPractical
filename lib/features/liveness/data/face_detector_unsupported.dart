import 'package:camera/camera.dart';
import 'package:flutter/services.dart';

import '../../../core/models/face_observation.dart';

/// Placeholder used where ML Kit is not compiled, including the browser.
class MlKitFaceDetectionService {
  Future<void> initialize() async {}

  Future<List<FaceObservation>> detect({
    required CameraImage image,
    required CameraDescription camera,
    required DeviceOrientation orientation,
    required bool invertHeadTurn,
  }) async {
    return const [];
  }

  Future<void> dispose() async {}
}
