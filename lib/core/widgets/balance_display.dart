import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../utilities/money.dart';

class BalanceDisplay extends StatelessWidget {
  const BalanceDisplay({
    super.key,
    required this.amountMinor,
    required this.hidden,
    required this.label,
  });

  final int amountMinor;
  final bool hidden;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.nova;
    final shown = hidden ? '$label hidden' : formatMoney(amountMinor);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xs),
        Semantics(
          label: shown,
          child: ExcludeSemantics(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: hidden ? 0 : 1),
              duration: motionOf(context, const Duration(milliseconds: 700)),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) {
                final animated = (amountMinor * value).round();
                return FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    hidden ? '••••••' : formatMoney(animated),
                    key: const Key('available-balance'),
                    style: Theme.of(context).textTheme.displaySmall,
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
