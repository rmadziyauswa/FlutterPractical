import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_config.dart';
import '../../../app/app_controller.dart';
import '../../../app/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utilities/formatters.dart';
import '../../../core/utilities/greeting.dart';
import '../../../core/utilities/haptics.dart';
import '../../../core/utilities/money.dart';
import '../../../core/widgets/balance_display.dart';
import '../../../core/widgets/demo_mode_indicator.dart';
import '../../../core/widgets/spending_chart.dart';
import '../../../core/widgets/transaction_list_tile.dart';
import '../../../core/widgets/virtual_debit_card.dart';
import '../../../core/widgets/wallet_integration_card.dart';
import '../../../domain/ledger.dart';
import '../../../domain/wallet_platform.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  SpendingRange _range = SpendingRange.days30;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final now = ref.watch(clockProvider)();
    final summary = AccountSummary.compute(state, now);
    final colors = context.nova;
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 720;
    final provider = resolveWalletProvider(
      state.demo.walletPreview,
      Theme.of(context).platform,
    );
    final recent = state.visibleTransactions.take(5).toList();
    final report = Ledger.report(state.visibleTransactions, now, _range);
    final verification = state.verification;

    final header = _Header(
      initials: state.customer.initials,
      greeting: '${timeGreeting(now)}, ${state.customer.firstName}.',
      unread: state.unreadCount,
    );
    final balance = _BalanceSection(
      summary: summary,
      hidden: state.balanceHidden,
      onToggle: () {
        NovaHaptics.tap();
        ref
            .read(accountRepositoryProvider)
            .setBalanceHidden(!state.balanceHidden);
      },
    );
    final chart = SpendingChart(
      report: report,
      range: _range,
      onRangeChanged: (value) => setState(() => _range = value),
    );

    return RefreshIndicator(
      onRefresh: () => ref.read(accountRepositoryProvider).refresh(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.xxl,
        ),
        children: [
          header,
          const SizedBox(height: AppSpacing.lg),
          if (wide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    children: [
                      balance,
                      const SizedBox(height: AppSpacing.lg),
                      VirtualDebitCard(
                        card: state.card,
                        onTap: () => context.go('/cards'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(child: _panel(chart)),
              ],
            )
          else ...[
            balance,
            const SizedBox(height: AppSpacing.lg),
            VirtualDebitCard(
              card: state.card,
              onTap: () => context.go('/cards'),
            ),
            const SizedBox(height: AppSpacing.lg),
            _panel(chart),
          ],
          const SizedBox(height: AppSpacing.lg),
          WalletIntegrationCard(
            provider: provider,
            provisioned: state.wallet != null,
            suspended: state.wallet?.suspended ?? false,
            detail: state.wallet == null
                ? null
                : 'Linked ${formatLongDate(state.wallet!.provisionedAt)}',
            onPressed: () => context.push('/wallet'),
          ),
          const SizedBox(height: AppSpacing.lg),
          _IdentityCard(
            statusLabel: verification.statusLabel,
            verified: verification.isVerified,
            date: verification.verifiedAt,
            onPressed: () => context.push('/verify'),
          ),
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Recent activity',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              TextButton(
                onPressed: () => context.go('/activity'),
                child: const Text('View all'),
              ),
            ],
          ),
          if (state.demo.hideTransactions)
            Text(
              'Transaction history is hidden by the demo preview.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
            )
          else if (recent.isEmpty)
            Text(
              'No transactions yet.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
            )
          else
            for (final transaction in recent)
              TransactionListTile(
                transaction: transaction,
                onTap: () => context.push('/activity/${transaction.id}'),
              ),
          const SizedBox(height: AppSpacing.md),
          Text(
            AppConfig.financialDisclaimer,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _panel(Widget child) {
    final colors = context.nova;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: colors.border),
      ),
      child: child,
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.initials,
    required this.greeting,
    required this.unread,
  });

  final String initials;
  final String greeting;
  final int unread;

  @override
  Widget build(BuildContext context) {
    final colors = context.nova;
    return Row(
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: colors.primary.withValues(alpha: 0.12),
          child: Text(
            initials,
            style: TextStyle(
              color: colors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(greeting, style: Theme.of(context).textTheme.titleLarge),
        ),
        const DemoModeIndicator(),
        const SizedBox(width: AppSpacing.xs),
        IconButton(
          tooltip: unread == 0
              ? 'Notifications'
              : '$unread unread notifications',
          onPressed: () => context.push('/notifications'),
          icon: Badge(
            isLabelVisible: unread > 0,
            label: Text('$unread'),
            child: const Icon(Icons.notifications_none_rounded),
          ),
        ),
      ],
    );
  }
}

class _BalanceSection extends StatelessWidget {
  const _BalanceSection({
    required this.summary,
    required this.hidden,
    required this.onToggle,
  });

  final AccountSummary summary;
  final bool hidden;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final colors = context.nova;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: BalanceDisplay(
                amountMinor: summary.availableMinor,
                hidden: hidden,
                label: 'Available · ${summary.currencyCode}',
              ),
            ),
            IconButton(
              key: const Key('balance-toggle'),
              tooltip: hidden ? 'Show balance' : 'Hide balance',
              onPressed: onToggle,
              icon: Icon(
                hidden
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: _Stat(
                label: 'Income this month',
                value: hidden
                    ? '••••'
                    : formatMoney(summary.incomeThisMonthMinor),
                color: colors.success,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _Stat(
                label: 'Spent this month',
                value: hidden
                    ? '••••'
                    : formatMoney(summary.spendingThisMonthMinor),
                color: colors.textPrimary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _IdentityCard extends StatelessWidget {
  const _IdentityCard({
    required this.statusLabel,
    required this.verified,
    required this.date,
    required this.onPressed,
  });

  final String statusLabel;
  final bool verified;
  final DateTime? date;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.nova;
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
          Text('Identity', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            verified
                ? 'Identity verified (Demo)${date == null ? '' : ' · ${formatLongDate(date!)}'}'
                : 'Verify your identity',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            verified
                ? 'The demonstration check is complete. Wallet provisioning can use this simulated status.'
                : 'Completing demo verification unlocks simulated mobile wallet provisioning. This is not a real identity check.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(
              key: const Key('verify-identity'),
              onPressed: onPressed,
              child: Text(verified ? statusLabel : 'Verify your identity'),
            ),
          ),
        ],
      ),
    );
  }
}
