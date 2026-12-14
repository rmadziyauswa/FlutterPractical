import 'package:flutter/material.dart';

import '../../app/app_config.dart';
import '../models/finance_models.dart';
import '../theme/app_spacing.dart';
import '../utilities/formatters.dart';

class VirtualDebitCard extends StatelessWidget {
  const VirtualDebitCard({
    super.key,
    required this.card,
    this.onTap,
    this.compact = false,
  });

  final VirtualCard card;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final frozen = card.isFrozen;
    return Semantics(
      button: onTap != null,
      label:
          '${AppConfig.name} virtual debit card ending ${card.last4}. ${frozen ? 'Frozen.' : 'Active.'} Expires ${formatExpiry(card.expiryMonth, card.expiryYear)}.',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          child: AspectRatio(
            aspectRatio: 1.586,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.xl),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF3C2F86),
                    Color(0xFF1A1733),
                    Color(0xFF12182B),
                  ],
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33101828),
                    blurRadius: 24,
                    offset: Offset(0, 12),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.xl),
                child: Stack(
                  children: [
                    const CustomPaint(
                      painter: _CardPatternPainter(),
                      child: SizedBox.expand(),
                    ),
                    if (frozen) const ColoredBox(color: Color(0x66F8FAFC)),
                    FittedBox(
                      fit: BoxFit.contain,
                      alignment: Alignment.centerLeft,
                      child: MediaQuery(
                        data: MediaQuery.of(
                          context,
                        ).copyWith(textScaler: TextScaler.noScaling),
                        child: SizedBox(
                          width: 340,
                          height: 214,
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      AppConfig.name.toUpperCase(),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 1.2,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const Spacer(),
                                    _Pill(
                                      label: frozen ? 'Frozen' : 'Virtual',
                                      icon: frozen
                                          ? Icons.ac_unit_rounded
                                          : Icons.contactless_rounded,
                                    ),
                                  ],
                                ),
                                const Spacer(),
                                const _ChipAndContactless(),
                                const SizedBox(height: 10),
                                Text(
                                  maskedCardNumber(card.last4),
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.95),
                                    fontSize: compact ? 16 : 18,
                                    letterSpacing: 1.6,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _Meta(
                                        label: 'Cardholder',
                                        value: card.holderName,
                                      ),
                                    ),
                                    _Meta(
                                      label: 'Expires',
                                      value: formatExpiry(
                                        card.expiryMonth,
                                        card.expiryYear,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.62),
            fontSize: 10,
            letterSpacing: 0.8,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.4,
          ),
        ),
      ],
    );
  }
}

class _ChipAndContactless extends StatelessWidget {
  const _ChipAndContactless();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        CustomPaint(size: Size(36, 28), painter: _ChipPainter()),
        SizedBox(width: 12),
        CustomPaint(size: Size(22, 22), painter: _ContactlessPainter()),
      ],
    );
  }
}

class _ChipPainter extends CustomPainter {
  const _ChipPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(5),
    );
    canvas.drawRRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFF6D58A), Color(0xFFC9962E)],
        ).createShader(Offset.zero & size),
    );
    final line = Paint()
      ..color = const Color(0xFF8A6420)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, size.height * 0.35),
      Offset(size.width, size.height * 0.35),
      line,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.65),
      Offset(size.width, size.height * 0.65),
      line,
    );
    canvas.drawLine(
      Offset(size.width * 0.35, 0),
      Offset(size.width * 0.35, size.height),
      line,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ContactlessPainter extends CustomPainter {
  const _ContactlessPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final center = Offset(size.width * 0.15, size.height * 0.5);
    for (final radius in [6.0, 10.0, 14.0]) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -0.9,
        1.8,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CardPatternPainter extends CustomPainter {
  const _CardPatternPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.05);
    canvas.drawCircle(Offset(size.width * 0.9, size.height * -0.1), 90, paint);
    canvas.drawCircle(Offset(size.width * 0.15, size.height * 1.15), 70, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
