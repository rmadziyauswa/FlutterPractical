import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_config.dart';
import '../../../app/app_controller.dart';
import '../../../core/models/wallet_models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utilities/formatters.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/loading_skeleton.dart';
import '../../../core/widgets/success_animation.dart';
import '../../../core/widgets/virtual_debit_card.dart';
import '../../../domain/wallet_eligibility.dart';
import '../../../domain/wallet_platform.dart';
import 'wallet_flow_controller.dart';

class WalletFlowScreen extends ConsumerStatefulWidget {
  const WalletFlowScreen({super.key});

  @override
  ConsumerState<WalletFlowScreen> createState() => _WalletFlowScreenState();
}

class _WalletFlowScreenState extends ConsumerState<WalletFlowScreen> {
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    Future<void>.microtask(() => ref.read(walletFlowProvider.notifier).begin());
  }

  Future<void> _cancel() async {
    final leave = await showConfirmationDialog(
      context: context,
      title: 'Cancel simulated setup?',
      message: 'No card will be added to a real wallet.',
      confirmLabel: 'Cancel setup',
    );
    if (!leave || !mounted) return;
    ref.read(walletFlowProvider.notifier).cancel();
  }

  @override
  Widget build(BuildContext context) {
    final flow = ref.watch(walletFlowProvider);
    final app = ref.watch(appControllerProvider);
    final provider = resolveWalletProvider(
      app.demo.walletPreview,
      Theme.of(context).platform,
    );
    final apple = provider == WalletProviderKind.applePay;
    return PopScope(
      canPop:
          flow.step == WalletUiStep.outcome ||
          flow.step == WalletUiStep.blocked,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _cancel();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(apple ? 'Apple Wallet (Demo)' : 'Google Wallet (Demo)'),
          leading: IconButton(
            tooltip: 'Close',
            onPressed: () {
              if (flow.step == WalletUiStep.outcome ||
                  flow.step == WalletUiStep.blocked) {
                context.pop();
              } else {
                _cancel();
              }
            },
            icon: const Icon(Icons.close),
          ),
        ),
        body: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: switch (flow.step) {
              WalletUiStep.checking => const _Checking(),
              WalletUiStep.blocked => _Blocked(
                decision: flow.decision!,
                onVerify: () => context.push('/verify?resumeWallet=true'),
                onDone: () => context.pop(),
                onCards: () => context.go('/cards'),
              ),
              WalletUiStep.preview => _Preview(
                provider: provider,
                onContinue: () =>
                    ref.read(walletFlowProvider.notifier).showTerms(),
              ),
              WalletUiStep.terms => _Terms(
                accepted: flow.acceptedTerms,
                onChanged: (value) =>
                    ref.read(walletFlowProvider.notifier).setAccepted(value),
                onContinue: () =>
                    ref.read(walletFlowProvider.notifier).provision(provider),
              ),
              WalletUiStep.provisioning => _Provisioning(
                provider: provider,
                message: WalletFlowState.messages[flow.messageIndex],
              ),
              WalletUiStep.outcome => _Outcome(
                provider: provider,
                result: flow.result,
                onDone: () => context.pop(),
                onRetry: () => ref.read(walletFlowProvider.notifier).begin(),
                onViewWallet: () => context.go('/cards'),
              ),
            },
          ),
        ),
      ),
    );
  }
}

class _Checking extends StatelessWidget {
  const _Checking();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LoadingSkeleton(height: 28, width: 220),
          SizedBox(height: AppSpacing.md),
          LoadingSkeleton(height: 16),
          SizedBox(height: AppSpacing.sm),
          LoadingSkeleton(height: 16, width: 240),
          SizedBox(height: AppSpacing.xl),
          Text('Checking whether this demo card can be added.'),
        ],
      ),
    );
  }
}

class _Preview extends ConsumerWidget {
  const _Preview({required this.provider, required this.onContinue});

  final WalletProviderKind provider;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final card = ref.watch(appControllerProvider).card;
    final colors = context.nova;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              VirtualDebitCard(card: card),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Add to simulated ${provider.walletName}',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Contactless payments in this demo are a preview. The card ending ${card.last4} stays inside ${AppConfig.name}.',
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.lg),
              _line(context, 'Cardholder', card.holderName),
              _line(context, 'Number', maskedCardNumber(card.last4)),
              _line(context, 'Wallet', provider.walletName),
              _line(
                context,
                'Device',
                demoDeviceLabel(Theme.of(context).platform),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: PrimaryButton(
            key: const Key('wallet-continue'),
            label: 'Continue',
            onPressed: onContinue,
          ),
        ),
      ],
    );
  }
}

class _Terms extends StatelessWidget {
  const _Terms({
    required this.accepted,
    required this.onChanged,
    required this.onContinue,
  });

  final bool accepted;
  final ValueChanged<bool> onChanged;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Text(
                'Before you continue',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              const _TermsBody(),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            children: [
              CheckboxListTile(
                key: const Key('wallet-terms-accept'),
                contentPadding: EdgeInsets.zero,
                value: accepted,
                onChanged: (value) => onChanged(value ?? false),
                title: const Text(
                  'I understand this is a demonstration and no real card will be added.',
                ),
              ),
              PrimaryButton(
                label: 'Agree and continue',
                onPressed: accepted ? onContinue : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TermsBody extends StatelessWidget {
  const _TermsBody();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: rootBundle.loadString(
        'assets/documents/simulated_wallet_terms.md',
      ),
      builder: (context, snapshot) {
        return Text(
          snapshot.data ?? AppConfig.walletDisclaimer,
          style: Theme.of(context).textTheme.bodyMedium,
        );
      },
    );
  }
}

class _Provisioning extends StatelessWidget {
  const _Provisioning({required this.provider, required this.message});

  final WalletProviderKind provider;
  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.nova;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          const Spacer(),
          Icon(Icons.phone_iphone, size: 72, color: colors.primary),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Linking simulated ${provider.walletName}',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.lg),
          const LinearProgressIndicator(),
          const Spacer(),
          Text(
            AppConfig.walletDisclaimer,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _Blocked extends StatelessWidget {
  const _Blocked({
    required this.decision,
    required this.onVerify,
    required this.onDone,
    required this.onCards,
  });

  final WalletEligibilityDecision decision;
  final VoidCallback onVerify;
  final VoidCallback onDone;
  final VoidCallback onCards;

  @override
  Widget build(BuildContext context) {
    final verify = decision.reason == WalletFailureReason.verificationRequired;
    final frozen = decision.reason == WalletFailureReason.cardFrozen;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _title(decision.reason),
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(decision.message, style: Theme.of(context).textTheme.bodyLarge),
          const Spacer(),
          if (verify)
            PrimaryButton(label: 'Verify your identity', onPressed: onVerify),
          if (frozen) ...[
            PrimaryButton(label: 'Review card', onPressed: onCards),
            const SizedBox(height: AppSpacing.sm),
          ],
          SecondaryButton(label: 'Done', onPressed: onDone),
        ],
      ),
    );
  }

  String _title(WalletFailureReason reason) {
    return switch (reason) {
      WalletFailureReason.verificationRequired => 'Identity check required',
      WalletFailureReason.cardFrozen => 'Card frozen',
      WalletFailureReason.alreadyProvisioned => 'Already in the demo wallet',
      WalletFailureReason.unsupportedDevice => 'Unsupported in this demo',
      WalletFailureReason.walletUnavailable => 'Simulated wallet unavailable',
      _ => 'Unable to continue',
    };
  }
}

class _Outcome extends ConsumerWidget {
  const _Outcome({
    required this.provider,
    required this.result,
    required this.onDone,
    required this.onRetry,
    required this.onViewWallet,
  });

  final WalletProviderKind provider;
  final WalletProvisionResult? result;
  final VoidCallback onDone;
  final VoidCallback onRetry;
  final VoidCallback onViewWallet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final success = result is WalletProvisionSuccess;
    final record = success ? (result as WalletProvisionSuccess).record : null;
    final failure = result is WalletProvisionFailure
        ? result as WalletProvisionFailure
        : null;
    final card = ref.watch(appControllerProvider).card;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        if (success) ...[
          const Center(child: SuccessAnimation()),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Demo card added successfully',
            key: const Key('wallet-done'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'The card ending ${record!.cardLast4} was added only to the simulated ${provider.walletName} inside ${AppConfig.name}.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          VirtualDebitCard(card: card, compact: true),
          const SizedBox(height: AppSpacing.md),
          Text('Confirmed ${formatDateTime(record.provisionedAt)}'),
          Text('Reference ${record.fictionalReference}'),
          const SizedBox(height: AppSpacing.xl),
          PrimaryButton(label: 'Done', onPressed: onDone),
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(label: 'View demo wallet', onPressed: onViewWallet),
        ] else ...[
          Text(
            _failureTitle(failure?.reason),
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            failure?.message ??
                walletFailureMessage(WalletFailureReason.unexpected),
          ),
          const SizedBox(height: AppSpacing.xl),
          PrimaryButton(label: 'Try again', onPressed: onRetry),
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(label: 'Done', onPressed: onDone),
        ],
      ],
    );
  }

  String _failureTitle(WalletFailureReason? reason) {
    return switch (reason) {
      WalletFailureReason.issuerRejection => 'Issuer declined the demo',
      WalletFailureReason.timeout => 'Simulated wallet timed out',
      WalletFailureReason.cancelled => 'Setup cancelled',
      WalletFailureReason.walletUnavailable => 'Simulated wallet unavailable',
      WalletFailureReason.alreadyProvisioned => 'Already in the demo wallet',
      WalletFailureReason.unsupportedDevice => 'Unsupported in this demo',
      _ => 'Setup did not finish',
    };
  }
}

Widget _line(BuildContext context, String label, String value) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}
