import 'package:flutter/material.dart';

import '../../app/app_config.dart';
import '../theme/app_colors.dart';

class NovaMark extends StatelessWidget {
  const NovaMark({super.key, this.size = 72, this.onDark = false});

  final double size;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final colors = context.nova;
    return Semantics(
      label: AppConfig.name,
      excludeSemantics: true,
      child: CustomPaint(
        size: Size.square(size),
        painter: _NovaMarkPainter(
          background: onDark ? colors.primary : colors.inverse,
          stroke: onDark ? Colors.white : colors.primary,
          accent: colors.accent,
        ),
      ),
    );
  }
}

class _NovaMarkPainter extends CustomPainter {
  _NovaMarkPainter({
    required this.background,
    required this.stroke,
    required this.accent,
  });

  final Color background;
  final Color stroke;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(size.width * 0.28);
    final rect = Offset.zero & size;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, radius),
      Paint()..color = background,
    );
    final strokeWidth = size.width * 0.09;
    final paint = Paint()
      ..color = stroke
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final left = size.width * 0.28;
    final right = size.width * 0.74;
    final top = size.height * 0.22;
    final bottom = size.height * 0.78;
    final midY = size.height * 0.5;
    final path = Path()
      ..moveTo(left, top)
      ..lineTo(left, bottom)
      ..moveTo(left, midY)
      ..lineTo(right, top)
      ..moveTo(left, midY)
      ..lineTo(right, bottom);
    canvas.drawPath(path, paint);
    canvas.drawCircle(
      Offset(size.width * 0.78, size.height * 0.22),
      size.width * 0.045,
      Paint()..color = accent,
    );
  }

  @override
  bool shouldRepaint(covariant _NovaMarkPainter oldDelegate) => false;
}
