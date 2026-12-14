import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_config.dart';
import '../../../app/app_controller.dart';
import '../../../app/providers.dart';
import '../../../core/models/persisted_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utilities/formatters.dart';
import '../../../core/widgets/app_bottom_sheet.dart';

class PersonalInfoScreen extends ConsumerWidget {
  const PersonalInfoScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customer = ref.watch(appControllerProvider).customer;
    return _page(
      context,
      'Personal information',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'This profile is preconfigured sample data for the demonstration.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: context.nova.textSecondary),
          ),
          const SizedBox(height: AppSpacing.lg),
          _row(context, 'Name', customer.fullName),
          _row(
            context,
            'Date of birth',
            formatMediumDate(customer.dateOfBirth),
          ),
          _row(context, 'Demo ID', customer.id),
          _row(context, 'Email', customer.email),
          _row(context, 'Phone', customer.phone),
          _row(context, 'Address', customer.address),
        ],
      ),
    );
  }
}

class AppearanceScreen extends ConsumerWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(appControllerProvider).themePreference;
    return _page(
      context,
      'Appearance',
      RadioGroup<NovaThemePreference>(
        groupValue: current,
        onChanged: (value) {
          if (value == null) return;
          ref.read(settingsRepositoryProvider).setTheme(value);
        },
        child: Column(
          children: [
            for (final preference in NovaThemePreference.values)
              RadioListTile<NovaThemePreference>(
                value: preference,
                title: Text(switch (preference) {
                  NovaThemePreference.system => 'Follow system',
                  NovaThemePreference.light => 'Light',
                  NovaThemePreference.dark => 'Dark',
                }),
              ),
          ],
        ),
      ),
    );
  }
}

class NotificationPreferencesScreen extends ConsumerWidget {
  const NotificationPreferencesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(appControllerProvider).notificationsEnabled;
    return _page(
      context,
      'Notifications',
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('In-app notifications'),
        subtitle: const Text(
          'When paused, new demonstration notices are not added. Existing notices stay in the inbox.',
        ),
        value: enabled,
        onChanged: (value) =>
            ref.read(notificationRepositoryProvider).setEnabled(value),
      ),
    );
  }
}

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _page(
      context,
      'Privacy',
      Text(
        AppConfig.privacySummary,
        style: Theme.of(context).textTheme.bodyLarge,
      ),
    );
  }
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.nova;
    return _page(
      context,
      'About',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppConfig.name,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            AppConfig.tagline,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            '${AppConfig.category}. Version ${AppConfig.version}.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            '${AppConfig.name} is an offline demonstration. It does not connect to a bank, card network, Apple Pay, Google Pay, or an identity provider.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Typography uses Inter, licensed under the SIL Open Font License. Facial measurements, when a camera is available, use on-device ML Kit face detection. That detector is a movement demonstration, not identity verification.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class ResetDemoButton extends ConsumerWidget {
  const ResetDemoButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return OutlinedButton(
      key: const Key('reset-demo'),
      onPressed: () async {
        final confirmed = await showConfirmationDialog(
          context: context,
          title: 'Reset demonstration?',
          message:
              'Balances, cards, verification, wallets, and notifications return to the original sample. Onboarding stays complete.',
          confirmLabel: 'Reset',
          destructive: true,
        );
        if (!confirmed) return;
        final now = ref.read(clockProvider)();
        await ref.read(accountRepositoryProvider).resetDemonstration(now: now);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Demonstration data restored.')),
        );
      },
      child: const Text('Reset demonstration data'),
    );
  }
}

Widget _page(BuildContext context, String title, Widget child) {
  return Scaffold(
    appBar: AppBar(title: Text(title)),
    body: ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [child],
    ),
  );
}

Widget _row(BuildContext context, String label, String value) {
  final colors = context.nova;
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 2),
        Text(
          value,
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: colors.textPrimary),
        ),
      ],
    ),
  );
}
