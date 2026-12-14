import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_controller.dart';
import '../../../app/providers.dart';
import '../../../core/models/demo_configuration.dart';
import '../../../core/models/wallet_models.dart';
import '../../../core/utilities/haptics.dart';

enum WalletUiStep { checking, blocked, preview, terms, provisioning, outcome }

class WalletFlowState {
  const WalletFlowState({
    required this.step,
    this.decision,
    this.acceptedTerms = false,
    this.messageIndex = 0,
    this.result,
  });

  final WalletUiStep step;
  final WalletEligibilityDecision? decision;
  final bool acceptedTerms;
  final int messageIndex;
  final WalletProvisionResult? result;

  static const messages = [
    'Checking card eligibility.',
    'Confirming demo identity status.',
    'Preparing simulated digital credentials.',
    'Linking demo wallet.',
    'Completing setup.',
  ];

  WalletFlowState copyWith({
    WalletUiStep? step,
    WalletEligibilityDecision? decision,
    bool? acceptedTerms,
    int? messageIndex,
    WalletProvisionResult? result,
    bool clearResult = false,
  }) {
    return WalletFlowState(
      step: step ?? this.step,
      decision: decision ?? this.decision,
      acceptedTerms: acceptedTerms ?? this.acceptedTerms,
      messageIndex: messageIndex ?? this.messageIndex,
      result: clearResult ? null : (result ?? this.result),
    );
  }
}

class WalletFlowController extends Notifier<WalletFlowState> {
  int _token = 0;

  @override
  WalletFlowState build() {
    return const WalletFlowState(step: WalletUiStep.checking);
  }

  bool _alive(int token) => token == _token && ref.mounted;

  Future<void> begin() async {
    final token = ++_token;
    state = const WalletFlowState(step: WalletUiStep.checking);
    final decision = await ref
        .read(walletRepositoryProvider)
        .checkEligibility();
    if (!_alive(token)) return;
    if (!decision.allowed) {
      state = WalletFlowState(step: WalletUiStep.blocked, decision: decision);
      return;
    }
    state = const WalletFlowState(step: WalletUiStep.preview);
  }

  void showTerms() {
    if (state.step != WalletUiStep.preview) return;
    state = state.copyWith(step: WalletUiStep.terms);
  }

  void setAccepted(bool value) {
    state = state.copyWith(acceptedTerms: value);
  }

  Future<void> provision(WalletProviderKind provider) async {
    if (!state.acceptedTerms || state.step == WalletUiStep.provisioning) return;
    final token = ++_token;
    state = state.copyWith(
      step: WalletUiStep.provisioning,
      messageIndex: 0,
      clearResult: true,
    );
    final latency = ref.read(appControllerProvider).demo.latency;
    for (var index = 0; index < WalletFlowState.messages.length; index++) {
      if (!_alive(token)) return;
      state = state.copyWith(messageIndex: index);
      await Future<void>.delayed(latency.step);
    }
    if (!_alive(token)) return;
    final result = await ref.read(walletRepositoryProvider).provision(provider);
    if (!_alive(token)) {
      if (result is WalletProvisionSuccess) {
        await ref.read(walletRepositoryProvider).remove();
      }
      return;
    }
    if (result is WalletProvisionSuccess) NovaHaptics.success();
    state = state.copyWith(step: WalletUiStep.outcome, result: result);
  }

  void cancel() {
    _token++;
    state = WalletFlowState(
      step: WalletUiStep.outcome,
      result: const WalletProvisionFailure(
        reason: WalletFailureReason.cancelled,
        message: 'Simulated provisioning was cancelled. No card was added.',
      ),
    );
  }
}

final walletFlowProvider =
    NotifierProvider.autoDispose<WalletFlowController, WalletFlowState>(
      WalletFlowController.new,
    );
