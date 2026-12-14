import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_config.dart';
import '../../../app/app_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utilities/formatters.dart';
import '../../../core/widgets/demo_mode_indicator.dart';
import '../../../core/widgets/status_badge.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final colors = context.nova;
    final customer = state.customer;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: colors.primary.withValues(alpha: 0.12),
                  child: Text(
                    customer.initials,
                    style: TextStyle(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        customer.fullName,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        customer.id,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const DemoModeIndicator(compact: false),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            StatusBadge(
              label: state.verification.statusLabel,
              color: state.verification.isVerified
                  ? colors.success
                  : colors.primary,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Account opened ${formatLongDate(customer.createdAt)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.lg),
            _tile(
              context,
              Icons.badge_outlined,
              'Personal information',
              '/profile/personal',
            ),
            _tile(
              context,
              Icons.verified_user_outlined,
              'Identity verification',
              '/verify',
            ),
            _tile(
              context,
              Icons.account_balance_wallet_outlined,
              'Digital wallets',
              '/wallet',
            ),
            _tile(context, Icons.contrast, 'Appearance', '/profile/appearance'),
            _tile(
              context,
              Icons.notifications_outlined,
              'Notification preferences',
              '/profile/notifications',
            ),
            _tile(context, Icons.lock_outline, 'Privacy', '/profile/privacy'),
            _tile(
              context,
              Icons.info_outline,
              'About ${AppConfig.shortName}',
              '/profile/about',
            ),
            _tile(context, Icons.tune, 'Demo settings', '/profile/demo'),
          ],
        ),
      ),
    );
  }

  Widget _tile(
    BuildContext context,
    IconData icon,
    String title,
    String route,
  ) {
    final colors = context.nova;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: colors.primary),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push(route),
    );
  }
}
