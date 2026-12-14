import 'package:flutter/material.dart';

import '../../app/app_config.dart';
import '../models/wallet_models.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'buttons.dart';

class WalletIntegrationCard extends StatelessWidget {
  const WalletIntegrationCard({
    super.key,
    required this.provider,
    required this.provisioned,
    required this.suspended,
    required this.onPressed,
    this.enabled = true,
    this.detail,
  });

  final WalletProviderKind provider;
  final bool provisioned;
  final bool suspended;
  final VoidCallback? onPressed;
  final bool enabled;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final colors = context.nova;
    final title = provisioned
        ? 'Added to simulated ${provider.walletName}'
        : provider.addLabel;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.wallet_outlined, color: colors.primary),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      provider.shortName,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      'Demonstration only',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            provisioned
                ? 'This virtual card is linked inside ${AppConfig.name}’s simulated ${provider.walletName}. It was not added to the operating system wallet.'
                : 'Add the virtual card to a simulated ${provider.walletName} to preview contactless setup. No real card is provisioned.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
          ),
          if (suspended) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Suspended for demo use while the card is frozen.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: colors.warning),
            ),
          ],
          if (detail != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(detail!, style: Theme.of(context).textTheme.bodySmall),
          ],
          const SizedBox(height: AppSpacing.md),
          PrimaryButton(
            key: const Key('add-wallet'),
            label: title,
            onPressed: enabled ? onPressed : null,
          ),
        ],
      ),
    );
  }
}
