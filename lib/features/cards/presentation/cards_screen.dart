import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_controller.dart';
import '../../../app/providers.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/models/finance_models.dart';
import '../../../core/models/wallet_models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utilities/formatters.dart';
import '../../../core/utilities/money.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../core/widgets/virtual_debit_card.dart';
import '../../../domain/wallet_platform.dart';

class CardsScreen extends ConsumerWidget {
  const CardsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final card = state.card;
    final colors = context.nova;
    final provider = resolveWalletProvider(
      state.demo.walletPreview,
      Theme.of(context).platform,
    );
    final wallet = state.wallet;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Text('Cards', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: AppSpacing.lg),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: VirtualDebitCard(card: card),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _InfoPanel(
              rows: [
                _Row('Card number', maskedCardNumber(card.last4)),
                _Row('Cardholder', card.holderName),
                _Row('Type', card.productName),
                _Row(
                  'Expires',
                  formatExpiry(card.expiryMonth, card.expiryYear),
                ),
                _Row('Status', card.isFrozen ? 'Frozen' : 'Active'),
                _Row('Issued', formatLongDate(card.issuedAt)),
                _Row(
                  'Wallet',
                  wallet == null
                      ? 'Not in simulated ${provider.walletName}'
                      : wallet.suspended
                      ? 'Suspended in simulated ${wallet.provider.walletName}'
                      : 'In simulated ${wallet.provider.walletName}',
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Only the last four digits are stored. This card number cannot be used for payment.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.lg),
            SwitchListTile(
              key: const Key('freeze-card'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Freeze card'),
              subtitle: Text(
                card.isFrozen
                    ? 'New simulated payments and wallet provisioning are paused.'
                    : 'Freeze the demo card to pause simulated wallet provisioning.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              value: card.isFrozen,
              onChanged: (value) =>
                  ref.read(cardRepositoryProvider).setFrozen(value),
            ),
            if (card.isFrozen)
              Text(
                'Wallet provisioning is unavailable while the card is frozen.',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: colors.warning),
              ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Daily spending limit',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Fictional limit for this demonstration. It does not control a real card.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            _LimitControl(
              value: card.dailyLimitMinor,
              onCommit: (value) async {
                try {
                  await ref.read(cardRepositoryProvider).setDailyLimit(value);
                } on AppException catch (error) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(error.message)));
                }
              },
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Digital wallets',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                StatusBadge(
                  label: wallet == null ? 'Not added' : 'Simulated',
                  color: wallet == null ? colors.textSecondary : colors.accent,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(provider.walletName),
              subtitle: Text(
                wallet == null
                    ? 'Not linked in the demonstration.'
                    : 'Added ${formatLongDate(wallet.provisionedAt)} · ${wallet.fictionalReference}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/wallet'),
            ),
            if (wallet != null)
              OutlinedButton(
                onPressed: () async {
                  final confirmed = await showConfirmationDialog(
                    context: context,
                    title: 'Remove demo card?',
                    message:
                        'This removes the card from the simulated ${wallet.provider.walletName} only.',
                    confirmLabel: 'Remove',
                    destructive: true,
                  );
                  if (confirmed) {
                    await ref.read(walletRepositoryProvider).remove();
                  }
                },
                child: const Text('Remove from simulated wallet'),
              ),
          ],
        ),
      ),
    );
  }
}

class _LimitControl extends StatefulWidget {
  const _LimitControl({required this.value, required this.onCommit});

  final int value;
  final ValueChanged<int> onCommit;

  @override
  State<_LimitControl> createState() => _LimitControlState();
}

class _LimitControlState extends State<_LimitControl> {
  late int _draft = widget.value;

  @override
  void didUpdateWidget(covariant _LimitControl oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && _draft != widget.value) {
      _draft = widget.value;
    }
  }

  void _commit(int next) {
    final clamped = CardLimitBounds.clamp(next);
    setState(() => _draft = clamped);
    if (clamped != widget.value) widget.onCommit(clamped);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.nova;
    final fraction =
        (_draft - CardLimitBounds.minMinor) /
        (CardLimitBounds.maxMinor - CardLimitBounds.minMinor);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          formatMoney(_draft),
          key: const Key('daily-limit'),
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            IconButton(
              tooltip: 'Decrease limit',
              onPressed: _draft <= CardLimitBounds.minMinor
                  ? null
                  : () => _commit(_draft - CardLimitBounds.stepMinor),
              icon: const Icon(Icons.remove),
            ),
            Expanded(
              child: Semantics(
                label: 'Daily limit ${formatMoney(_draft)}',
                slider: true,
                value: formatMoney(_draft),
                increasedValue: formatMoney(
                  CardLimitBounds.clamp(_draft + CardLimitBounds.stepMinor),
                ),
                decreasedValue: formatMoney(
                  CardLimitBounds.clamp(_draft - CardLimitBounds.stepMinor),
                ),
                onIncrease: _draft >= CardLimitBounds.maxMinor
                    ? null
                    : () => _commit(_draft + CardLimitBounds.stepMinor),
                onDecrease: _draft <= CardLimitBounds.minMinor
                    ? null
                    : () => _commit(_draft - CardLimitBounds.stepMinor),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return GestureDetector(
                      onHorizontalDragUpdate: (details) {
                        final width = constraints.maxWidth;
                        if (width <= 0) return;
                        final next =
                            CardLimitBounds.minMinor +
                            ((details.localPosition.dx / width) *
                                    (CardLimitBounds.maxMinor -
                                        CardLimitBounds.minMinor))
                                .round();
                        setState(() => _draft = CardLimitBounds.clamp(next));
                      },
                      onHorizontalDragEnd: (_) => _commit(_draft),
                      child: SizedBox(
                        height: 48,
                        child: Stack(
                          alignment: Alignment.centerLeft,
                          children: [
                            Container(
                              height: 6,
                              decoration: BoxDecoration(
                                color: colors.border,
                                borderRadius: BorderRadius.circular(99),
                              ),
                            ),
                            FractionallySizedBox(
                              widthFactor: fraction.clamp(0, 1),
                              child: Container(
                                height: 6,
                                decoration: BoxDecoration(
                                  color: colors.primary,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            IconButton(
              tooltip: 'Increase limit',
              onPressed: _draft >= CardLimitBounds.maxMinor
                  ? null
                  : () => _commit(_draft + CardLimitBounds.stepMinor),
              icon: const Icon(Icons.add),
            ),
          ],
        ),
      ],
    );
  }
}

class _InfoPanel extends StatelessWidget {
  const _InfoPanel({required this.rows});

  final List<_Row> rows;

  @override
  Widget build(BuildContext context) {
    final colors = context.nova;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        children: [
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      row.label,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Text(
                      row.value,
                      textAlign: TextAlign.end,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Row {
  const _Row(this.label, this.value);
  final String label;
  final String value;
}
