import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../../../core/models/verification_models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utilities/delete_temp_file.dart';
import '../../../core/widgets/buttons.dart';

class DocumentCameraCapture extends StatefulWidget {
  const DocumentCameraCapture({
    super.key,
    required this.type,
    required this.onCaptured,
  });

  final DocumentType type;
  final VoidCallback onCaptured;

  @override
  State<DocumentCameraCapture> createState() => _DocumentCameraCaptureState();
}

class _DocumentCameraCaptureState extends State<DocumentCameraCapture>
    with WidgetsBindingObserver {
  CameraController? _controller;
  String? _error;
  String? _flashNote;
  XFile? _shot;
  Uint8List? _preview;
  var _flash = false;
  var _session = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _open();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _releaseCamera().then((_) {
        if (mounted) setState(() {});
      });
    } else if (state == AppLifecycleState.resumed && _shot == null) {
      _open();
    }
  }

  Future<void> _open() async {
    final session = ++_session;
    await _releaseCamera(keepSession: true);
    if (!mounted || session != _session || _shot != null) return;
    try {
      final cameras = await availableCameras();
      if (!mounted || session != _session) return;
      if (cameras.isEmpty) {
        setState(
          () => _error =
              'No camera is available. Use the sample document instead.',
        );
        return;
      }
      final back = cameras.cast<CameraDescription?>().firstWhere(
        (camera) => camera?.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        back!,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted || session != _session) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _error = null;
      });
    } on CameraException catch (error) {
      if (!mounted || session != _session) return;
      setState(
        () => _error =
            error.description ??
            'Camera permission is required for a live capture.',
      );
    } on Object {
      if (!mounted || session != _session) return;
      setState(() => _error = 'The camera could not be opened.');
    }
  }

  Future<void> _releaseCamera({bool keepSession = false}) async {
    if (!keepSession) _session++;
    final controller = _controller;
    _controller = null;
    if (controller == null) return;
    try {
      await controller.dispose();
    } on Object {
      // The controller may already have been released with the activity.
    }
  }

  Future<void> _capture() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    final file = await controller.takePicture();
    final bytes = await file.readAsBytes();
    if (!mounted) {
      await _delete(file);
      return;
    }
    setState(() {
      _shot = file;
      _preview = bytes;
    });
  }

  Future<void> _delete(XFile? file) async {
    if (file == null) return;
    await deleteTempFile(file.path);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final controller = _controller;
    _controller = null;
    _session++;
    if (controller != null) {
      controller.dispose();
    }
    final shot = _shot;
    _shot = null;
    _preview = null;
    if (shot != null) {
      deleteTempFile(shot.path);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.nova;
    final controller = _controller;
    return Column(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: _preview != null
                ? Image.memory(_preview!, fit: BoxFit.cover)
                : controller != null && controller.value.isInitialized
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      CameraPreview(controller),
                      IgnorePointer(
                        child: Center(
                          child: AspectRatio(
                            aspectRatio: widget.type.frameAspect,
                            child: Container(
                              margin: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                : ColoredBox(
                    color: colors.inverse,
                    child: Center(
                      child: Text(
                        _error ?? 'Opening camera…',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
          ),
        ),
        if (_flashNote != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            _flashNote!,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        const Text(
          'Photograph only a sample or non-sensitive test document. The photo is deleted when you leave this step.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.sm),
        if (_shot == null)
          Row(
            children: [
              IconButton(
                tooltip: _flash ? 'Turn flash off' : 'Turn flash on',
                onPressed: controller == null
                    ? null
                    : () async {
                        final next = !_flash;
                        try {
                          await controller.setFlashMode(
                            next ? FlashMode.torch : FlashMode.off,
                          );
                          if (mounted) setState(() => _flash = next);
                        } on Object {
                          if (mounted) {
                            setState(
                              () => _flashNote =
                                  'Flash is not available on this camera.',
                            );
                          }
                        }
                      },
                icon: Icon(_flash ? Icons.flash_on : Icons.flash_off),
              ),
              Expanded(
                child: PrimaryButton(
                  label: 'Capture',
                  onPressed: controller == null ? null : _capture,
                ),
              ),
            ],
          )
        else
          Row(
            children: [
              Expanded(
                child: SecondaryButton(
                  label: 'Retake',
                  onPressed: () async {
                    final shot = _shot;
                    setState(() {
                      _shot = null;
                      _preview = null;
                    });
                    await _delete(shot);
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: PrimaryButton(
                  label: 'Use photo',
                  onPressed: widget.onCaptured,
                ),
              ),
            ],
          ),
      ],
    );
  }
}
