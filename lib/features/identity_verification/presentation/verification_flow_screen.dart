import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_config.dart';
import '../../../app/app_controller.dart';
import '../../../app/providers.dart';
import '../../../data/repositories/verification_repository.dart';
import '../../../core/models/demo_configuration.dart';
import '../../../core/models/verification_models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utilities/formatters.dart';
import '../../../core/utilities/haptics.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/success_animation.dart';
import '../../../core/widgets/verification_progress_stepper.dart';
import '../../liveness/presentation/liveness_stage.dart';
import 'document_camera.dart';
import 'sample_document.dart';

class VerificationFlowScreen extends ConsumerStatefulWidget {
  const VerificationFlowScreen({super.key, required this.resumeWallet});

  final bool resumeWallet;

  @override
  ConsumerState<VerificationFlowScreen> createState() =>
      _VerificationFlowScreenState();
}

class _VerificationFlowScreenState
    extends ConsumerState<VerificationFlowScreen> {
  String _country = issuingCountries.first;
  var _busy = false;
  var _showCamera = false;
  var _simulateLiveness = false;
  var _processingStarted = false;
  var _consented = false;

  VerificationRepository get _repo => ref.read(verificationRepositoryProvider);

  Future<void> _leave() async {
    final status = ref.read(appControllerProvider).verification.status;
    if (status == VerificationStatus.notStarted ||
        status == VerificationStatus.verified ||
        status == VerificationStatus.cancelled ||
        status == VerificationStatus.failed ||
        status == VerificationStatus.pendingReview) {
      if (mounted) context.pop();
      return;
    }
    final leave = await showConfirmationDialog(
      context: context,
      title: 'Leave verification?',
      message: 'You can continue this demonstration later.',
      confirmLabel: 'Leave',
    );
    if (!leave || !mounted) return;
    await _repo.cancel();
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(appControllerProvider).verification;
    final scenario = ref.watch(appControllerProvider).demo.cameraScenario;
    ref.listen(appControllerProvider, (previous, next) {
      final becameProcessing =
          next.verification.status == VerificationStatus.processing &&
          previous?.verification.status != VerificationStatus.processing;
      if (becameProcessing) _processingStarted = false;
    });

    if (session.status == VerificationStatus.livenessInProgress) {
      return Scaffold(
        backgroundColor: context.nova.inverse,
        body: LivenessStage(
          key: ValueKey(_simulateLiveness),
          simulated: _simulateLiveness,
          onUseSimulation: () => setState(() => _simulateLiveness = true),
          onFinished: (succeeded) async {
            await _repo.finishLiveness(
              simulated: _simulateLiveness,
              succeeded: succeeded,
            );
          },
        ),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Identity check'),
          leading: IconButton(
            tooltip: 'Close',
            onPressed: _leave,
            icon: const Icon(Icons.close),
          ),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: _body(session, scenario),
          ),
        ),
      ),
    );
  }

  Widget _body(VerificationSession session, CameraScenario scenario) {
    return switch (session.status) {
      VerificationStatus.notStarted ||
      VerificationStatus.cancelled => _intro(false),
      VerificationStatus.documentSelection => _documents(),
      VerificationStatus.documentCapture => _capture(session),
      VerificationStatus.documentReview => _review(session),
      VerificationStatus.livenessPreparation ||
      VerificationStatus.consentRequired => _prepare(scenario),
      VerificationStatus.processing => _processing(),
      VerificationStatus.pendingReview => _pending(session),
      VerificationStatus.verified => _verified(session),
      VerificationStatus.failed => _failed(session),
      VerificationStatus.livenessInProgress => const SizedBox.shrink(),
    };
  }

  Widget _intro(bool continuing) {
    final colors = context.nova;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            children: [
              Text(
                'Verify your identity',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'A short demonstration: choose a sample document, review fictional details, then follow a few facial movements. About 1–2 minutes.',
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.lg),
              const VerificationProgressStepper(
                status: VerificationStatus.documentSelection,
              ),
              const SizedBox(height: AppSpacing.lg),
              _bullet('Select a passport, identity card, or licence.'),
              _bullet('Capture a photo or use the bundled sample document.'),
              _bullet('Follow the facial movement prompts.'),
              _bullet(
                'Receive a simulated result. No regulated check is performed.',
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                AppConfig.identityDisclaimer,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        PrimaryButton(
          key: const Key('verify-start'),
          label: 'Start verification',
          onPressed: () => _repo.start(resumeWallet: widget.resumeWallet),
        ),
      ],
    );
  }

  Widget _documents() {
    return ListView(
      children: [
        const VerificationProgressStepper(
          status: VerificationStatus.documentSelection,
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Choose a document',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text('Issuing country', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final country in issuingCountries)
              ChoiceChip(
                label: Text(country),
                selected: country == _country,
                onSelected: (_) => setState(() => _country = country),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        for (final type in DocumentType.values)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: _DocumentChoice(
              type: type,
              onTap: () => _repo.selectDocument(type: type, country: _country),
            ),
          ),
        Text(
          'The country and document change the capture instructions. They are not a regulatory eligibility rule.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _capture(VerificationSession session) {
    final type = session.documentType ?? DocumentType.passport;
    final country = session.issuingCountry ?? _country;
    return ListView(
      children: [
        const VerificationProgressStepper(
          status: VerificationStatus.documentCapture,
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Position the sample document inside the frame. Avoid reflections, keep it visible, and hold the device steady.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          '$country · ${type.label}${type.capturesBack ? ' · front and back' : ''}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: _showCamera ? 420 : null,
          child: _showCamera
              ? DocumentCameraCapture(
                  type: type,
                  onCaptured: () => _submit(usedSample: false),
                )
              : SampleDocumentArt(type: type, country: country),
        ),
        if (type.capturesBack && !_showCamera) ...[
          const SizedBox(height: AppSpacing.sm),
          SampleDocumentArt(type: type, country: country, side: 'Back'),
        ],
        const SizedBox(height: AppSpacing.md),
        if (_busy)
          const Center(child: CircularProgressIndicator())
        else ...[
          PrimaryButton(
            key: const Key('use-sample-document'),
            label: 'Use sample document',
            onPressed: () => _submit(usedSample: true),
          ),
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(
            label: _showCamera ? 'Hide camera' : 'Capture with camera',
            onPressed: () => setState(() => _showCamera = !_showCamera),
          ),
        ],
      ],
    );
  }

  Future<void> _submit({required bool usedSample}) async {
    setState(() => _busy = true);
    final result = await _repo.submitDocument(usedSample: usedSample);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _showCamera = false;
    });
    if (!result.accepted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(result.message)));
    }
  }

  Widget _review(VerificationSession session) {
    final type = session.documentType ?? DocumentType.passport;
    final mismatch =
        ref.read(appControllerProvider).demo.verificationScenario ==
        VerificationScenario.informationMismatch;
    return ListView(
      children: [
        const VerificationProgressStepper(
          status: VerificationStatus.documentReview,
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Review sample details',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'This information is sample data. It was not extracted from your identity document.',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: context.nova.textSecondary),
        ),
        const SizedBox(height: AppSpacing.lg),
        _fact('Full name', SampleIdentity.fullName),
        _fact('Date of birth', formatMediumDate(SampleIdentity.dateOfBirth)),
        _fact('Document', type.label),
        _fact('Issuing country', session.issuingCountry ?? _country),
        _fact('Document number', type.maskedIdentifier),
        if (session.livenessSimulated || session.usedSampleDocument)
          _fact(
            'Source',
            session.usedSampleDocument ? 'Bundled sample' : 'Camera preview',
          ),
        if (mismatch) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            'The selected demo scenario will report a mock information mismatch when you continue.',
            style: TextStyle(color: context.nova.warning),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        PrimaryButton(
          label: 'Continue',
          onPressed: () => _repo.confirmReview(),
        ),
        const SizedBox(height: AppSpacing.sm),
        SecondaryButton(
          label: 'Retake',
          onPressed: () => _repo.retakeDocument(),
        ),
      ],
    );
  }

  Widget _prepare(CameraScenario scenario) {
    final forcedSimulation = switch (scenario) {
      CameraScenario.simulatedCamera ||
      CameraScenario.noFace ||
      CameraScenario.multipleFaces ||
      CameraScenario.challengeTimeout => true,
      _ => false,
    };
    return Column(
      children: [
        Expanded(
          child: ListView(
            children: [
              const VerificationProgressStepper(
                status: VerificationStatus.livenessPreparation,
              ),
              const SizedBox(height: AppSpacing.lg),
              const Center(child: _FaceSketch()),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Facial movement demonstration',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              _bullet('Find a well-lit environment.'),
              _bullet('Position your face within the frame.'),
              _bullet(
                'Keep the phone steady and follow the movement instructions.',
              ),
              _bullet('Remove face coverings if you are comfortable doing so.'),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Camera frames are processed on this device. No biometric template is created and images are not uploaded. The verification result is still simulated.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: _consented,
          onChanged: (value) => setState(() => _consented = value ?? false),
          title: const Text(
            'I agree to a local camera demonstration or a labelled simulation.',
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (forcedSimulation ||
            scenario == CameraScenario.cameraUnavailable ||
            scenario == CameraScenario.permissionDenied)
          PrimaryButton(
            key: const Key('simulate-liveness'),
            label: 'Simulate facial check',
            onPressed: _consented ? () => _openLiveness(simulated: true) : null,
          )
        else ...[
          PrimaryButton(
            label: 'Continue with camera',
            onPressed: _consented
                ? () => _openLiveness(simulated: false)
                : null,
          ),
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(
            key: const Key('simulate-liveness'),
            label: 'Simulate facial check',
            onPressed: _consented ? () => _openLiveness(simulated: true) : null,
          ),
        ],
        if (scenario == CameraScenario.permissionDenied ||
            scenario == CameraScenario.cameraUnavailable) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            scenario == CameraScenario.permissionDenied
                ? 'Demo settings are simulating a denied camera permission.'
                : 'Demo settings are simulating a camera that is unavailable.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }

  Future<void> _openLiveness({required bool simulated}) async {
    setState(() => _simulateLiveness = simulated);
    final status = ref.read(appControllerProvider).verification.status;
    if (status == VerificationStatus.livenessPreparation) {
      await _repo.beginLiveness();
    }
    if (ref.read(appControllerProvider).verification.status ==
        VerificationStatus.consentRequired) {
      await _repo.grantConsent();
    }
  }

  Widget _processing() {
    if (!_processingStarted) {
      _processingStarted = true;
      Future<void>.microtask(() async {
        await _repo.runProcessing();
        if (mounted) NovaHaptics.success();
      });
    }
    return ListView(
      children: [
        const VerificationProgressStepper(
          status: VerificationStatus.processing,
        ),
        const SizedBox(height: AppSpacing.xl),
        Text(
          'Reviewing the demonstration',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.md),
        _bullet('Reviewing sample identity document.'),
        _bullet('Checking facial challenge completion.'),
        _bullet('Processing demo identity information.'),
        _bullet('Generating verification outcome.'),
        const SizedBox(height: AppSpacing.lg),
        const LinearProgressIndicator(),
      ],
    );
  }

  Widget _pending(VerificationSession session) {
    return ListView(
      children: [
        Text(
          'Pending review',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        const Text(
          'The sample is in a simulated review queue. No person is reviewing it. This is not a real compliance review.',
        ),
        const SizedBox(height: AppSpacing.md),
        if (session.reference != null) Text('Reference ${session.reference}'),
        const SizedBox(height: AppSpacing.xl),
        PrimaryButton(
          label: 'Check status',
          onPressed: () async {
            final verified = await _repo.checkPendingReview();
            if (!mounted) return;
            if (!verified) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Still in the simulated queue. Wait a few seconds, or resolve it from Demo settings.',
                  ),
                ),
              );
            }
          },
        ),
      ],
    );
  }

  Widget _verified(VerificationSession session) {
    return ListView(
      children: [
        const Center(child: SuccessAnimation()),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Identity verified (Demo)',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        if (session.reference != null)
          Text('Reference ${session.reference}', textAlign: TextAlign.center),
        if (session.verifiedAt != null)
          Text(
            formatLongDate(session.verifiedAt!),
            textAlign: TextAlign.center,
          ),
        const SizedBox(height: AppSpacing.md),
        Text(
          session.livenessSimulated
              ? 'The facial movement step used the simulator. Camera detection did not run.'
              : 'The facial movement step used the device camera. It did not create a biometric identity.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.lg),
        _fact('Document', 'Completed'),
        _fact(
          'Facial movements',
          session.livenessCompleted ? 'Completed' : 'Skipped',
        ),
        _fact('Decision', 'Simulated success'),
        const SizedBox(height: AppSpacing.xl),
        PrimaryButton(
          label: session.resumeWalletAfter ? 'Continue to wallet' : 'Done',
          onPressed: () {
            if (session.resumeWalletAfter) {
              context.go('/wallet');
            } else if (context.canPop()) {
              context.pop();
            } else {
              context.go('/dashboard');
            }
          },
        ),
      ],
    );
  }

  Widget _failed(VerificationSession session) {
    final message = switch (session.failureReason) {
      VerificationFailureReason.documentQuality =>
        'The sample document did not pass the simulated quality check. You can capture it again. No authenticity check was performed.',
      VerificationFailureReason.facialChallengeIncomplete =>
        'The facial movement demonstration was not completed.',
      VerificationFailureReason.informationMismatch =>
        'The mock check reported that the sample information did not match. This is not a real document comparison.',
      VerificationFailureReason.serviceUnavailable =>
        'The mock verification service is unavailable. Change the demo scenario or try again.',
      VerificationFailureReason.none =>
        'The demonstration could not be completed.',
    };
    return ListView(
      children: [
        Text(
          session.statusLabel,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: AppSpacing.md),
        Text(message),
        const SizedBox(height: AppSpacing.xl),
        PrimaryButton(label: 'Try again', onPressed: () => _repo.retry()),
        const SizedBox(height: AppSpacing.sm),
        SecondaryButton(
          label: 'Demo settings',
          onPressed: () => context.push('/profile/demo'),
        ),
      ],
    );
  }

  Widget _bullet(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('•  '),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }

  Widget _fact(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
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
}

class _DocumentChoice extends StatelessWidget {
  const _DocumentChoice({required this.type, required this.onTap});

  final DocumentType type;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.nova;
    final icon = switch (type) {
      DocumentType.passport => Icons.menu_book_outlined,
      DocumentType.nationalId => Icons.badge_outlined,
      DocumentType.driversLicence => Icons.directions_car_outlined,
    };
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: colors.border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Icon(icon, color: colors.primary),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      type.label,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      type.description,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FaceSketch extends StatelessWidget {
  const _FaceSketch();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 140,
      height: 180,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: context.nova.primary, width: 3),
      ),
      child: Icon(
        Icons.face_retouching_natural,
        size: 64,
        color: context.nova.primary,
      ),
    );
  }
}
