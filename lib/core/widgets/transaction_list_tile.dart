import 'package:flutter/material.dart';

import '../models/finance_models.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../utilities/formatters.dart';
import '../utilities/money.dart';
import 'category_icon.dart';

class TransactionListTile extends StatelessWidget {
  const TransactionListTile({
    super.key,
    required this.transaction,
    required this.onTap,
  });

  final BankTransaction transaction;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.nova;
    final incoming = transaction.direction == TransactionDirection.incoming;
    final amountColor = switch (transaction.status) {
      TransactionStatus.declined => colors.textSecondary,
      TransactionStatus.pending => colors.warning,
      TransactionStatus.completed =>
        incoming ? colors.success : colors.textPrimary,
    };
    final signed = incoming
        ? formatMoney(transaction.amountMinor, showSign: true)
        : formatMoney(-transaction.amountMinor);
    return Semantics(
      button: true,
      label:
          '${transaction.merchant}, ${formatShortDate(transaction.occurredAt)}, $signed, ${transaction.status.name}',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Row(
            children: [
              CategoryIcon(category: transaction.category),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transaction.merchant,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 15,
                        decoration:
                            transaction.status == TransactionStatus.declined
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${formatShortDate(transaction.occurredAt)} · ${transaction.status.label}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                signed,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: amountColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
