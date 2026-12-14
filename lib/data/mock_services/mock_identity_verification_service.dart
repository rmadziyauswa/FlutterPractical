import 'dart:math';

import '../../core/models/demo_configuration.dart';

class DocumentAnalysisResult {
  const DocumentAnalysisResult({required this.accepted, required this.message});

  final bool accepted;
  final String message;
}

abstract class IdentityVerificationService {
  Future<DocumentAnalysisResult> analyzeDocument({
    required VerificationScenario scenario,
    required Duration latency,
    required bool usedSample,
  });
}

class MockIdentityVerificationService implements IdentityVerificationService {
  const MockIdentityVerificationService();

  @override
  Future<DocumentAnalysisResult> analyzeDocument({
    required VerificationScenario scenario,
    required Duration latency,
    required bool usedSample,
  }) async {
    await Future<void>.delayed(latency);
    if (scenario == VerificationScenario.documentRejected) {
      return const DocumentAnalysisResult(
        accepted: false,
        message:
            'The sample document did not pass the simulated quality check. No authenticity check was performed.',
      );
    }
    return DocumentAnalysisResult(
      accepted: true,
      message: usedSample
          ? 'Sample document captured. Image quality checked. Document information reviewed from demonstration data.'
          : 'Document captured. Image quality checked. The review still uses sample identity data, not text read from your photo.',
    );
  }
}

VerificationScenario effectiveVerificationScenario(DemoConfiguration demo) {
  if (!demo.randomizeFailures) return demo.verificationScenario;
  final values = VerificationScenario.values;
  final index = Random(
    demo.seed + 17 + demo.failureAttempt,
  ).nextInt(values.length);
  return values[index];
}
