import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import '../../../core/models/face_observation.dart';
import '../../../domain/face_coordinates.dart';

/// On-device face measurements. Frames are not stored or uploaded.
class MlKitFaceDetectionService {
  FaceDetector? _detector;

  Future<void> initialize() async {
    _detector ??= FaceDetector(
      options: FaceDetectorOptions(
        enableClassification: true,
        enableTracking: true,
        enableLandmarks: false,
        enableContours: false,
        performanceMode: FaceDetectorMode.fast,
        minFaceSize: 0.15,
      ),
    );
  }

  Future<List<FaceObservation>> detect({
    required CameraImage image,
    required CameraDescription camera,
    required DeviceOrientation orientation,
    required bool invertHeadTurn,
  }) async {
    final detector = _detector;
    if (detector == null) return const [];
    final rotation = _rotationDegrees(camera, orientation);
    final input = _inputImage(image, rotation);
    if (input == null) return const [];
    final faces = await detector.processImage(input);
    final front = camera.lensDirection == CameraLensDirection.front;
    return [
      for (final face in faces)
        FaceObservation(
          bounds: FaceCoordinateMapper.normalize(
            left: face.boundingBox.left,
            top: face.boundingBox.top,
            width: face.boundingBox.width,
            height: face.boundingBox.height,
            imageWidth: image.width,
            imageHeight: image.height,
            rotationDegrees: rotation,
          ),
          yawDegrees: FaceCoordinateMapper.userYaw(
            imageYaw: face.headEulerAngleY,
            frontCamera: front,
            invert: invertHeadTurn,
          ),
          pitchDegrees: face.headEulerAngleX,
          rollDegrees: face.headEulerAngleZ,
          leftEyeOpenProbability: face.leftEyeOpenProbability,
          rightEyeOpenProbability: face.rightEyeOpenProbability,
          smilingProbability: face.smilingProbability,
          trackingId: face.trackingId,
          brightness: _brightness(image),
        ),
    ];
  }

  Future<void> dispose() async {
    await _detector?.close();
    _detector = null;
  }

  InputImage? _inputImage(CameraImage image, int rotation) {
    if (Platform.isIOS) {
      if (image.planes.isEmpty) return null;
      final plane = image.planes.first;
      return InputImage.fromBytes(
        bytes: plane.bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: InputImageRotation.rotation0deg,
          format: InputImageFormat.bgra8888,
          bytesPerRow: plane.bytesPerRow,
        ),
      );
    }
    final nv21 = _nv21Bytes(image);
    if (nv21 == null) return null;
    return InputImage.fromBytes(
      bytes: nv21,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation:
            InputImageRotationValue.fromRawValue(rotation) ??
            InputImageRotation.rotation0deg,
        format: InputImageFormat.nv21,
        bytesPerRow: image.width,
      ),
    );
  }

  Uint8List? _nv21Bytes(CameraImage image) {
    if (image.planes.isEmpty) return null;
    if (image.planes.length == 1) return image.planes.first.bytes;
    if (image.planes.length < 3) return null;
    return _yuv420ToNv21(image);
  }

  Uint8List? _yuv420ToNv21(CameraImage image) {
    final width = image.width;
    final height = image.height;
    if (width <= 0 || height <= 0) return null;
    final yPlane = image.planes[0];
    final uPlane = image.planes[1];
    final vPlane = image.planes[2];
    final nv21 = Uint8List(width * height + (width * height) ~/ 2);
    var offset = 0;
    for (var row = 0; row < height; row++) {
      final start = row * yPlane.bytesPerRow;
      if (start < 0 || start + width > yPlane.bytes.length) return null;
      if (offset + width > nv21.length) return null;
      nv21.setRange(offset, offset + width, yPlane.bytes, start);
      offset += width;
    }
    final uvPixelStride = uPlane.bytesPerPixel ?? 1;
    final vPixelStride = vPlane.bytesPerPixel ?? 1;
    for (var row = 0; row < height ~/ 2; row++) {
      for (var col = 0; col < width ~/ 2; col++) {
        final uIndex = row * uPlane.bytesPerRow + col * uvPixelStride;
        final vIndex = row * vPlane.bytesPerRow + col * vPixelStride;
        if (offset + 1 >= nv21.length) return null;
        if (vIndex < 0 ||
            uIndex < 0 ||
            vIndex >= vPlane.bytes.length ||
            uIndex >= uPlane.bytes.length) {
          return null;
        }
        nv21[offset++] = vPlane.bytes[vIndex];
        nv21[offset++] = uPlane.bytes[uIndex];
      }
    }
    return nv21;
  }

  double? _brightness(CameraImage image) {
    if (image.planes.isEmpty) return null;
    final bytes = image.planes.first.bytes;
    if (bytes.isEmpty) return null;
    final isBgra =
        image.planes.length == 1 &&
        bytes.length >= image.width * image.height * 4;
    if (isBgra) {
      final stride = image.planes.first.bytesPerRow;
      var total = 0.0;
      var count = 0;
      final step = image.width > 40 ? image.width ~/ 20 : 1;
      for (var y = 0; y < image.height; y += step) {
        for (var x = 0; x < image.width; x += step) {
          final index = y * stride + x * 4;
          if (index + 2 >= bytes.length) continue;
          final blue = bytes[index];
          final green = bytes[index + 1];
          final red = bytes[index + 2];
          total += 0.2126 * red + 0.7152 * green + 0.0722 * blue;
          count++;
        }
      }
      if (count == 0) return null;
      return (total / count) / 255;
    }
    final step = bytes.length > 4000 ? bytes.length ~/ 2000 : 1;
    var total = 0;
    var count = 0;
    for (var index = 0; index < bytes.length; index += step) {
      total += bytes[index];
      count++;
    }
    if (count == 0) return null;
    return (total / count) / 255;
  }

  int _rotationDegrees(
    CameraDescription camera,
    DeviceOrientation orientation,
  ) {
    if (Platform.isIOS) return 0;
    const orientations = {
      DeviceOrientation.portraitUp: 0,
      DeviceOrientation.landscapeLeft: 90,
      DeviceOrientation.portraitDown: 180,
      DeviceOrientation.landscapeRight: 270,
    };
    final rotation = orientations[orientation];
    if (rotation == null) return camera.sensorOrientation;
    if (camera.lensDirection == CameraLensDirection.front) {
      return (camera.sensorOrientation + rotation) % 360;
    }
    return (camera.sensorOrientation - rotation + 360) % 360;
  }
}
