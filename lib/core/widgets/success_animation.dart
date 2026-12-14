import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class SuccessAnimation extends StatefulWidget {
  const SuccessAnimation({super.key, this.size = 88, this.color});

  final double size;
  final Color? color;

  @override
  State<SuccessAnimation> createState() => _SuccessAnimationState();
}

class _SuccessAnimationState extends State<SuccessAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isAnimating || _controller.isCompleted) return;
    if (context.reduceMotion) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? context.nova.success;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _CheckPainter(progress: _controller.value, color: color),
          );
        },
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  _CheckPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 4;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -1.2,
      6.2 * progress.clamp(0, 1),
      false,
      stroke,
    );
    if (progress > 0.45) {
      final t = ((progress - 0.45) / 0.55).clamp(0.0, 1.0);
      final path = Path()
        ..moveTo(size.width * 0.3, size.height * 0.52)
        ..lineTo(size.width * 0.45, size.height * 0.66)
        ..lineTo(size.width * 0.7, size.height * 0.38);
      final metric = path.computeMetrics().first;
      canvas.drawPath(metric.extractPath(0, metric.length * t), stroke);
    }
  }

  @override
  bool shouldRepaint(covariant _CheckPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
