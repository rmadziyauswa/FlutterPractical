import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_controller.dart';
import '../../../app/providers.dart';
import '../../../core/models/demo_configuration.dart';
import '../../../core/models/verification_models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../profile/presentation/profile_pages.dart';

class DemoSettingsScreen extends ConsumerWidget {
  const DemoSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final demo = state.demo;
    final colors = context.nova;
    Future<void> update(DemoConfiguration next) {
      return ref.read(settingsRepositoryProvider).updateDemo(next);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Demo settings')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Text(
            'These controls change the simulated outcomes. They are not security settings and do not talk to a bank or identity provider.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.lg),
          _section(
            context,
            'Wallet scenario',
            WalletScenario.values,
            demo.walletScenario,
            (value) => update(demo.copyWith(walletScenario: value)),
            (value) => _words(value.name),
          ),
          _section(
            context,
            'Identity scenario',
            VerificationScenario.values,
            demo.verificationScenario,
            (value) => update(demo.copyWith(verificationScenario: value)),
            (value) => _words(value.name),
          ),
          _section(
            context,
            'Camera scenario',
            CameraScenario.values,
            demo.cameraScenario,
            (value) => update(demo.copyWith(cameraScenario: value)),
            (value) => _words(value.name),
          ),
          _section(
            context,
            'Wallet preview',
            WalletPreviewOverride.values,
            demo.walletPreview,
            (value) => update(demo.copyWith(walletPreview: value)),
            (value) => switch (value) {
              WalletPreviewOverride.automatic => 'Automatic',
              WalletPreviewOverride.apple => 'Apple Wallet',
              WalletPreviewOverride.google => 'Google Wallet',
            },
          ),
          _section(
            context,
            'Response time',
            MockLatency.values,
            demo.latency,
            (value) => update(demo.copyWith(latency: value)),
            (value) => value.label,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Preview empty activity'),
            subtitle: const Text(
              'Hides the transaction list and chart. The balance stays.',
            ),
            value: demo.hideTransactions,
            onChanged: (value) =>
                update(demo.copyWith(hideTransactions: value)),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Randomize the next outcome'),
            subtitle: const Text(
              'Off by default. When on, the next wallet or verification attempt uses a seeded outcome instead of the selected success path.',
            ),
            value: demo.randomizeFailures,
            onChanged: (value) =>
                update(demo.copyWith(randomizeFailures: value)),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Reverse head-turn direction'),
            subtitle: const Text(
              'Use this on a device if a left turn is detected as a right turn.',
            ),
            value: demo.invertHeadTurn,
            onChanged: (value) => update(demo.copyWith(invertHeadTurn: value)),
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton(
            onPressed: () => ref.read(walletRepositoryProvider).remove(),
            child: Text(
              state.wallet == null
                  ? 'Wallet status is already clear'
                  : 'Reset wallet provisioning',
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton(
            onPressed:
                state.verification.status == VerificationStatus.notStarted
                ? null
                : () => ref.read(verificationRepositoryProvider).reset(),
            child: const Text('Reset identity verification'),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton(
            onPressed: () => ref
                .read(notificationRepositoryProvider)
                .seedSamples(ref.read(clockProvider)()),
            child: const Text('Seed notifications'),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton(
            onPressed: () async {
              await ref.read(accountRepositoryProvider).replayOnboarding();
              if (!context.mounted) return;
              context.go('/onboarding');
            },
            child: const Text('Replay onboarding'),
          ),
          if (state.verification.status ==
              VerificationStatus.pendingReview) ...[
            const SizedBox(height: AppSpacing.sm),
            FilledButton(
              onPressed: () =>
                  ref.read(verificationRepositoryProvider).resolvePendingNow(),
              child: const Text('Resolve simulated review now'),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          const ResetDemoButton(),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  Widget _section<T>(
    BuildContext context,
    String title,
    List<T> values,
    T selected,
    ValueChanged<T> onChanged,
    String Function(T value) label,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final value in values)
                ChoiceChip(
                  label: Text(label(value)),
                  selected: value == selected,
                  onSelected: (_) => onChanged(value),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

String _words(String value) {
  final buffer = StringBuffer();
  for (var index = 0; index < value.length; index++) {
    final char = value[index];
    if (index > 0 && char.toUpperCase() == char && char.toLowerCase() != char) {
      buffer.write(' ');
    }
    buffer.write(index == 0 ? char.toUpperCase() : char);
  }
  return buffer.toString();
}
