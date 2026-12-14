import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

class DemoModeIndicator extends StatelessWidget {
  const DemoModeIndicator({super.key, this.compact = true});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.nova;
    return Semantics(
      label: 'Demonstration mode',
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 8 : 10,
          vertical: compact ? 4 : 6,
        ),
        decoration: BoxDecoration(
          color: colors.accent.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Text(
          compact ? 'DEMO' : 'Demonstration',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: colors.accent,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
          ),
        ),
      ),
    );
  }
}
