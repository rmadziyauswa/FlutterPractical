import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_controller.dart';
import '../../../core/models/demo_configuration.dart';
import '../../../core/models/face_observation.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../domain/challenge_sequence.dart';
import '../../../domain/liveness_machine.dart';
import '../../../domain/simulated_observations.dart';
import '../data/face_detector.dart';

class LivenessStage extends ConsumerStatefulWidget {
  const LivenessStage({
    super.key,
    required this.simulated,
    required this.onFinished,
    this.onUseSimulation,
  });

  final bool simulated;
  final void Function(bool succeeded) onFinished;
  final VoidCallback? onUseSimulation;

  @override
  ConsumerState<LivenessStage> createState() => _LivenessStageState();
}

class _LivenessStageState extends ConsumerState<LivenessStage>
    with WidgetsBindingObserver {
  late LivenessState _state;
  SimulatedObservationSource? _source;
  MlKitFaceDetectionService? _detector;
  CameraController? _camera;
  int _token = 0;
  var _busy = false;
  DateTime _lastFrame = DateTime.fromMillisecondsSinceEpoch(0);
  String? _cameraError;
  var _reported = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final demo = ref.read(appControllerProvider).demo;
    final timeout = demo.cameraScenario == CameraScenario.challengeTimeout
        ? const Duration(seconds: 2)
        : const Duration(seconds: 12);
    _state = LivenessState.initial(
      sequence: buildChallengeSequence(demo.seed),
      thresholds: LivenessThresholds(
        challengeTimeout: timeout,
        alignTimeout: timeout,
      ),
    );
    if (widget.simulated) {
      _source = SimulatedObservationSource(
        behavior: switch (demo.cameraScenario) {
          CameraScenario.noFace => SimulatedCameraBehavior.noFace,
          CameraScenario.multipleFaces => SimulatedCameraBehavior.multipleFaces,
          CameraScenario.challengeTimeout =>
            SimulatedCameraBehavior.unsatisfied,
          _ => SimulatedCameraBehavior.success,
        },
      );
      _runSimulation();
    } else {
      unawaited(_startCamera());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (widget.simulated) return;
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      unawaited(_stopCamera());
    } else if (state == AppLifecycleState.resumed) {
      unawaited(_resumeCamera());
    }
  }

  Future<void> _resumeCamera() async {
    await _stopCamera();
    if (!mounted || widget.simulated) return;
    setState(() {
      if (_state.status == LivenessSessionStatus.inProgress) {
        _state = LivenessMachine.retryCurrent(_state);
      }
    });
    await _startCamera();
  }

  Timer? _simulationTimer;
  DateTime _simulationNow = DateTime.now();

  void _runSimulation() {
    final token = ++_token;
    _simulationNow = DateTime.now();
    _simulationTimer?.cancel();
    _simulationTimer = Timer.periodic(const Duration(milliseconds: 30), (
      timer,
    ) {
      if (!mounted || token != _token) {
        timer.cancel();
        return;
      }
      _simulationNow = _simulationNow.add(const Duration(milliseconds: 30));
      setState(() {
        _state = LivenessMachine.reduce(
          _state,
          _source!.next(_state.current),
          _simulationNow,
        );
      });
      if (_state.status != LivenessSessionStatus.inProgress) {
        timer.cancel();
        _report();
      }
    });
  }

  Future<void> _startCamera() async {
    if (kIsWeb) {
      if (mounted) {
        setState(() {
          _cameraError =
              'On-device face detection runs on iOS and Android. Use the simulated facial check in this browser.';
        });
      }
      return;
    }
    final token = ++_token;
    try {
      final cameras = await availableCameras();
      final front = cameras.cast<CameraDescription?>().firstWhere(
        (camera) => camera?.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.isEmpty ? null : cameras.first,
      );
      if (front == null) {
        if (mounted) {
          setState(
            () => _cameraError = 'No camera is available on this device.',
          );
        }
        return;
      }
      final controller = CameraController(
        front,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: defaultTargetPlatform == TargetPlatform.android
            ? ImageFormatGroup.nv21
            : ImageFormatGroup.bgra8888,
      );
      _camera = controller;
      await controller.initialize();
      try {
        await controller.lockCaptureOrientation(DeviceOrientation.portraitUp);
      } on Object {
        // Orientation lock is optional. Detection still uses the reported orientation.
      }
      if (!mounted || token != _token) {
        await _disposeController(controller);
        return;
      }
      final detector = MlKitFaceDetectionService();
      await detector.initialize();
      _detector = detector;
      if (!mounted || token != _token) {
        await detector.dispose();
        await _disposeController(controller);
        return;
      }
      await controller.startImageStream((image) {
        unawaited(_onFrame(image, token));
      });
      if (mounted) setState(() => _cameraError = null);
    } on CameraException catch (error) {
      if (!mounted) return;
      setState(() => _cameraError = _cameraMessage(error.code));
    } on Object {
      if (!mounted) return;
      setState(() {
        _cameraError =
            'The camera demonstration could not start. You can use the simulated facial check instead.';
      });
    }
  }

  Future<void> _onFrame(CameraImage image, int token) async {
    if (_busy || !mounted || token != _token) return;
    final now = DateTime.now();
    if (now.difference(_lastFrame) < const Duration(milliseconds: 120)) return;
    final camera = _camera;
    final detector = _detector;
    if (camera == null || detector == null) return;
    _busy = true;
    _lastFrame = now;
    try {
      final faces = await detector.detect(
        image: image,
        camera: camera.description,
        orientation: camera.value.deviceOrientation,
        invertHeadTurn: ref.read(appControllerProvider).demo.invertHeadTurn,
      );
      if (!mounted || token != _token) return;
      setState(() {
        _state = LivenessMachine.reduce(_state, faces, DateTime.now());
      });
      _report();
    } on Object {
      // A single dropped frame should not fail the demonstration.
    } finally {
      _busy = false;
    }
  }

  void _report() {
    if (_reported || _state.status == LivenessSessionStatus.inProgress) return;
    _reported = true;
    widget.onFinished(_state.status == LivenessSessionStatus.succeeded);
  }

  Future<void> _stopCamera() async {
    _token++;
    final camera = _camera;
    _camera = null;
    final detector = _detector;
    _detector = null;
    if (camera != null) {
      await _disposeController(camera);
    }
    await detector?.dispose();
  }

  Future<void> _disposeController(CameraController camera) async {
    try {
      if (camera.value.isInitialized && camera.value.isStreamingImages) {
        await camera.stopImageStream();
      }
    } on Object {
      // The stream may already have stopped with the camera.
    }
    try {
      await camera.dispose();
    } on Object {
      // A second dispose can happen when the activity is already gone.
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _simulationTimer?.cancel();
    unawaited(_stopCamera());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.nova;
    final tone = _state.tone;
    final border = switch (tone) {
      FaceFrameTone.noFace => colors.textSecondary,
      FaceFrameTone.outside || FaceFrameTone.warning => colors.warning,
      FaceFrameTone.aligned || FaceFrameTone.inProgress => colors.primary,
      FaceFrameTone.completed => colors.success,
    };
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_camera != null && _camera!.value.isInitialized)
          CameraPreview(_camera!)
        else
          ColoredBox(
            color: colors.inverse,
            child: widget.simulated
                ? _SimulatedAvatar(kind: _state.current, tone: tone)
                : const SizedBox.shrink(),
          ),
        CustomPaint(painter: _OvalOverlayPainter(color: border)),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                Row(
                  children: [
                    if (widget.simulated)
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: colors.warning,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: const Text(
                            'Simulation — camera detection is not running',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      )
                    else
                      const Spacer(),
                    IconButton(
                      tooltip: 'Cancel',
                      color: Colors.white,
                      onPressed: () {
                        setState(() => _state = LivenessMachine.cancel(_state));
                        _report();
                      },
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  _state.guidance,
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(color: Colors.white),
                ),
                if (_state.detail != null)
                  Text(
                    _state.detail!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70),
                  ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Step ${_state.index + 1} of ${_state.sequence.length}',
                  style: const TextStyle(color: Colors.white70),
                ),
                if (_cameraError != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    _cameraError!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colors.warning),
                  ),
                  if (widget.onUseSimulation != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    TextButton(
                      onPressed: widget.onUseSimulation,
                      child: const Text('Simulate facial check'),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _cameraMessage(String code) {
    return switch (code) {
      'CameraAccessDenied' => 'Camera permission was denied.',
      'CameraAccessDeniedWithoutPrompt' =>
        'Camera permission is turned off. Enable it in Settings to use the live demonstration.',
      'CameraAccessRestricted' => 'Camera access is restricted on this device.',
      _ => 'The camera demonstration is unavailable.',
    };
  }
}

class _SimulatedAvatar extends StatelessWidget {
  const _SimulatedAvatar({required this.kind, required this.tone});

  final LivenessChallengeKind kind;
  final FaceFrameTone tone;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: CustomPaint(
        size: const Size(220, 280),
        painter: _AvatarPainter(kind: kind),
      ),
    );
  }
}

class _AvatarPainter extends CustomPainter {
  _AvatarPainter({required this.kind});

  final LivenessChallengeKind kind;

  @override
  void paint(Canvas canvas, Size size) {
    final dx = switch (kind) {
      LivenessChallengeKind.turnLeft => -28.0,
      LivenessChallengeKind.turnRight => 28.0,
      _ => 0.0,
    };
    canvas.save();
    canvas.translate(dx, 0);
    final face = Paint()..color = const Color(0xFFF2D2B6);
    canvas.drawOval(
      Rect.fromLTWH(
        size.width * 0.2,
        size.height * 0.12,
        size.width * 0.6,
        size.height * 0.7,
      ),
      face,
    );
    final feature = Paint()..color = const Color(0xFF3A2A22);
    final blink = kind == LivenessChallengeKind.blink;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.38, size.height * 0.42),
        width: 16,
        height: blink ? 3 : 12,
      ),
      feature,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.62, size.height * 0.42),
        width: 16,
        height: blink ? 3 : 12,
      ),
      feature,
    );
    final smile = Path();
    final smileDrop = kind == LivenessChallengeKind.smile ? 18.0 : 6.0;
    smile.moveTo(size.width * 0.38, size.height * 0.62);
    smile.quadraticBezierTo(
      size.width * 0.5,
      size.height * 0.62 + smileDrop,
      size.width * 0.62,
      size.height * 0.62,
    );
    canvas.drawPath(
      smile,
      Paint()
        ..color = const Color(0xFF3A2A22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AvatarPainter oldDelegate) =>
      oldDelegate.kind != kind;
}

class _OvalOverlayPainter extends CustomPainter {
  _OvalOverlayPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final oval = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: size.width * 0.72,
      height: size.height * 0.52,
    );
    canvas.saveLayer(Offset.zero & size, Paint());
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xCC090E1A),
    );
    canvas.drawOval(oval, Paint()..blendMode = BlendMode.clear);
    canvas.restore();
    canvas.drawOval(
      oval,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
  }

  @override
  bool shouldRepaint(covariant _OvalOverlayPainter oldDelegate) =>
      oldDelegate.color != color;
}
