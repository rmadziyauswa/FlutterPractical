import 'package:flutter/material.dart';

class NovaColors extends ThemeExtension<NovaColors> {
  const NovaColors({
    required this.background,
    required this.surface,
    required this.elevated,
    required this.primary,
    required this.onPrimary,
    required this.accent,
    required this.textPrimary,
    required this.textSecondary,
    required this.success,
    required this.warning,
    required this.error,
    required this.border,
    required this.cardStart,
    required this.cardEnd,
    required this.inverse,
  });

  final Color background;
  final Color surface;
  final Color elevated;
  final Color primary;
  final Color onPrimary;
  final Color accent;
  final Color textPrimary;
  final Color textSecondary;
  final Color success;
  final Color warning;
  final Color error;
  final Color border;
  final Color cardStart;
  final Color cardEnd;
  final Color inverse;

  static const light = NovaColors(
    background: Color(0xFFF5F7FB),
    surface: Color(0xFFFFFFFF),
    elevated: Color(0xFFFFFFFF),
    primary: Color(0xFF5145E5),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFF14B8A6),
    textPrimary: Color(0xFF101828),
    textSecondary: Color(0xFF667085),
    success: Color(0xFF16A34A),
    warning: Color(0xFFF59E0B),
    error: Color(0xFFDC2626),
    border: Color(0xFFE4E7EC),
    cardStart: Color(0xFF2A2158),
    cardEnd: Color(0xFF12182B),
    inverse: Color(0xFF0F172A),
  );

  static const dark = NovaColors(
    background: Color(0xFF090E1A),
    surface: Color(0xFF131B2C),
    elevated: Color(0xFF1C2639),
    primary: Color(0xFF8174FF),
    onPrimary: Color(0xFF0F172A),
    accent: Color(0xFF2DD4BF),
    textPrimary: Color(0xFFF8FAFC),
    textSecondary: Color(0xFF94A3B8),
    success: Color(0xFF4ADE80),
    warning: Color(0xFFFBBF24),
    error: Color(0xFFF87171),
    border: Color(0xFF2A3548),
    cardStart: Color(0xFF3A2E86),
    cardEnd: Color(0xFF151C2E),
    inverse: Color(0xFFF8FAFC),
  );

  @override
  NovaColors copyWith({
    Color? background,
    Color? surface,
    Color? elevated,
    Color? primary,
    Color? onPrimary,
    Color? accent,
    Color? textPrimary,
    Color? textSecondary,
    Color? success,
    Color? warning,
    Color? error,
    Color? border,
    Color? cardStart,
    Color? cardEnd,
    Color? inverse,
  }) {
    return NovaColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      elevated: elevated ?? this.elevated,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      accent: accent ?? this.accent,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      error: error ?? this.error,
      border: border ?? this.border,
      cardStart: cardStart ?? this.cardStart,
      cardEnd: cardEnd ?? this.cardEnd,
      inverse: inverse ?? this.inverse,
    );
  }

  @override
  NovaColors lerp(ThemeExtension<NovaColors>? other, double t) {
    if (other is! NovaColors) return this;
    return NovaColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      elevated: Color.lerp(elevated, other.elevated, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      error: Color.lerp(error, other.error, t)!,
      border: Color.lerp(border, other.border, t)!,
      cardStart: Color.lerp(cardStart, other.cardStart, t)!,
      cardEnd: Color.lerp(cardEnd, other.cardEnd, t)!,
      inverse: Color.lerp(inverse, other.inverse, t)!,
    );
  }
}

extension NovaContext on BuildContext {
  NovaColors get nova =>
      Theme.of(this).extension<NovaColors>() ?? NovaColors.light;

  bool get reduceMotion => MediaQuery.disableAnimationsOf(this);

  ThemeData get novaTheme => Theme.of(this);
}
