import 'package:flutter/material.dart';

import '../models/verification_models.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

class VerificationProgressStepper extends StatelessWidget {
  const VerificationProgressStepper({super.key, required this.status});

  final VerificationStatus status;

  @override
  Widget build(BuildContext context) {
    const labels = ['Document', 'Capture', 'Review', 'Face', 'Result'];
    final active = _index(status);
    final colors = context.nova;
    return Semantics(
      label:
          'Verification step ${active + 1} of ${labels.length}, ${labels[active]}',
      child: Row(
        children: [
          for (var index = 0; index < labels.length; index++) ...[
            Expanded(
              child: Column(
                children: [
                  Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: index <= active ? colors.primary : colors.border,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    labels[index],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: index <= active
                          ? colors.textPrimary
                          : colors.textSecondary,
                      fontWeight: index == active
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            if (index != labels.length - 1) const SizedBox(width: 6),
          ],
        ],
      ),
    );
  }

  int _index(VerificationStatus status) {
    return switch (status) {
      VerificationStatus.documentSelection => 0,
      VerificationStatus.documentCapture => 1,
      VerificationStatus.documentReview => 2,
      VerificationStatus.livenessPreparation ||
      VerificationStatus.consentRequired ||
      VerificationStatus.livenessInProgress => 3,
      _ => 4,
    };
  }
}
