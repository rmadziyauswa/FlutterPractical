import 'package:flutter/services.dart';

class NovaHaptics {
  const NovaHaptics._();

  static void tap() => HapticFeedback.selectionClick();

  static void confirm() => HapticFeedback.lightImpact();

  static void success() => HapticFeedback.mediumImpact();
}
