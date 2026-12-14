import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_controller.dart';
import '../../../core/models/finance_models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utilities/formatters.dart';
import '../../../core/utilities/money.dart';
import '../../../core/widgets/category_icon.dart';
import '../../../core/widgets/empty_state.dart';

class TransactionDetailScreen extends ConsumerWidget {
  const TransactionDetailScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    BankTransaction? transaction;
    for (final item in state.transactions) {
      if (item.id == id) transaction = item;
    }
    if (transaction == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          title: 'Transaction unavailable',
          message: 'This demonstration payment could not be found.',
        ),
      );
    }
    final item = transaction;
    final incoming = item.direction == TransactionDirection.incoming;
    final colors = context.nova;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          CategoryIcon(category: item.category, size: 56),
          const SizedBox(height: AppSpacing.md),
          Text(
            item.merchant,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            incoming
                ? formatMoney(item.amountMinor, showSign: true)
                : formatMoney(-item.amountMinor),
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
              color: incoming ? colors.success : colors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _line(context, 'Currency', item.currencyCode),
          _line(context, 'Date', formatDateTime(item.occurredAt)),
          _line(context, 'Category', item.category.label),
          _line(context, 'Status', item.status.label),
          _line(context, 'Payment method', item.paymentMethod),
          _line(context, 'Reference', item.reference),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'This reference is fictional. No money moved.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _line(BuildContext context, String label, String value) {
    final colors = context.nova;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
