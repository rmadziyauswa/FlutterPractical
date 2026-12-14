import '../core/models/face_observation.dart';

/// Converts an ML Kit face box into upright, normalized coordinates.
///
/// ML Kit's box is sometimes reported in the raw buffer and sometimes in the
/// upright image. Both interpretations are scored, and the one that lands
/// inside the frame is kept.
class FaceCoordinateMapper {
  const FaceCoordinateMapper._();

  static NormRect normalize({
    required double left,
    required double top,
    required double width,
    required double height,
    required int imageWidth,
    required int imageHeight,
    required int rotationDegrees,
  }) {
    final raw = _divide(
      left: left,
      top: top,
      width: width,
      height: height,
      frameWidth: imageWidth.toDouble(),
      frameHeight: imageHeight.toDouble(),
    );
    final upright = _upright(
      left: left,
      top: top,
      width: width,
      height: height,
      imageWidth: imageWidth,
      imageHeight: imageHeight,
      rotationDegrees: rotationDegrees,
    );
    if (rotationDegrees == 0 || rotationDegrees == 180) {
      return raw.isWithinFrame ? raw : upright;
    }
    return upright.isWithinFrame ? upright : raw;
  }

  /// ML Kit positive Euler Y points toward the right side of the image.
  ///
  /// A front-camera buffer is not mirrored. The person's own right appears on
  /// the left side of that buffer, so their right turn is a negative image yaw.
  static double? userYaw({
    required double? imageYaw,
    required bool frontCamera,
    required bool invert,
  }) {
    if (imageYaw == null) return null;
    var value = frontCamera ? -imageYaw : imageYaw;
    if (invert) value = -value;
    return value;
  }

  static NormRect _upright({
    required double left,
    required double top,
    required double width,
    required double height,
    required int imageWidth,
    required int imageHeight,
    required int rotationDegrees,
  }) {
    var nextLeft = left;
    var nextTop = top;
    var nextWidth = width;
    var nextHeight = height;
    switch (rotationDegrees) {
      case 90:
        nextLeft = top;
        nextTop = imageWidth - left - width;
        nextWidth = height;
        nextHeight = width;
      case 270:
        nextLeft = imageHeight - top - height;
        nextTop = left;
        nextWidth = height;
        nextHeight = width;
      case 180:
        nextLeft = imageWidth - left - width;
        nextTop = imageHeight - top - height;
      default:
        break;
    }
    final swapped = rotationDegrees == 90 || rotationDegrees == 270;
    return _divide(
      left: nextLeft,
      top: nextTop,
      width: nextWidth,
      height: nextHeight,
      frameWidth: (swapped ? imageHeight : imageWidth).toDouble(),
      frameHeight: (swapped ? imageWidth : imageHeight).toDouble(),
    );
  }

  static NormRect _divide({
    required double left,
    required double top,
    required double width,
    required double height,
    required double frameWidth,
    required double frameHeight,
  }) {
    if (frameWidth == 0 || frameHeight == 0) {
      return const NormRect(left: 0, top: 0, width: 0, height: 0);
    }
    return NormRect(
      left: left / frameWidth,
      top: top / frameHeight,
      width: width / frameWidth,
      height: height / frameHeight,
    );
  }
}
