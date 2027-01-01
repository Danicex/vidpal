import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../config/app_style.dart';
import '../../widgets/feedback.dart';
import '../../widgets/glass_surface.dart';
import '../../widgets/states.dart';
import 'display_script.dart';
import '../video_setting/video_setting_screen.dart';
import 'script_store.dart';
import 'video_export.dart';
import 'video_format.dart';

/// Live front-camera screen: pick a frame size, read your script, record.
class RecordScreen extends StatefulWidget {
  const RecordScreen({super.key});

  @override
  State<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends State<RecordScreen> {
  final _store = ScriptStore.instance;
  CameraController? _camera;
  late final AppLifecycleListener _lifecycle;
  VideoFormat _format = VideoFormat.portrait;
  String? _error;
  bool _opening = false;
  bool _busy = false; // starting, stopping or saving
  bool _recording = false;
  bool _paused = false;
  final _watch = Stopwatch();
  Timer? _ticker;
  int _scene = 0; // position of the script on screen
  String? _sceneVideoId;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    _lifecycle = AppLifecycleListener(onHide: _release, onShow: _openCamera);
    _openCamera();
    _store.addListener(_onScriptsChanged);
    _loadScripts();
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations(const []);
    _lifecycle.dispose();
    _store.removeListener(_onScriptsChanged);
    _ticker?.cancel();
    _camera?.dispose();
    super.dispose();
  }

  int get _sceneCount => _store.selected?.scripts.length ?? 0;

  void _onScriptsChanged() {
    setState(() {
      final id = _store.selected?.id;
      // A different video starts again at scene 1.
      if (id != _sceneVideoId) _scene = 0;
      _sceneVideoId = id;
      // Scripts may have been deleted.
      if (_scene >= _sceneCount) {
        _scene = _sceneCount == 0 ? 0 : _sceneCount - 1;
      }
    });
  }

  Future<void> _loadScripts() async {
    try {
      await _store.load();
    } catch (_) {
      if (mounted) showToast(context, 'Could not load scripts', error: true);
    }
  }

  Future<void> _openCamera() async {
    if (_opening || _camera != null) return;
    _opening = true;
    if (mounted) setState(() => _error = null);
    CameraController? camera;
    try {
      final front = (await availableCameras()).firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => throw CameraException('none', 'No front camera found.'),
      );
      camera = CameraController(front, ResolutionPreset.veryHigh);
      await camera.initialize();
      await camera.lockCaptureOrientation(DeviceOrientation.portraitUp);
      if (!mounted) {
        await camera.dispose();
        return;
      }
      setState(() => _camera = camera);
    } on CameraException catch (e) {
      await camera?.dispose();
      if (mounted) {
        setState(
          () => _error = e.code.contains('AccessDenied')
              ? 'Allow camera and microphone access in your phone settings.'
              : e.description ?? 'Could not open the camera.',
        );
      }
    } finally {
      _opening = false;
    }
  }

  Future<void> _release() async {
    if (_recording) await _stop();
    final state = WidgetsBinding.instance.lifecycleState;
    if (mounted &&
        (state == AppLifecycleState.resumed ||
            state == AppLifecycleState.inactive)) {
      return;
    }
    final camera = _camera;
    if (camera == null) return;
    _camera = null;
    if (mounted) setState(() {});
    await camera.dispose();
  }

  Future<void> _start() async {
    final camera = _camera;
    if (camera == null || _busy) return;
    setState(() => _busy = true);
    try {
      await camera.startVideoRecording();
      _watch
        ..reset()
        ..start();
      _ticker = Timer.periodic(
        const Duration(seconds: 1),
        (_) => setState(() {}),
      );
      _recording = true;
      _paused = false;
    } on CameraException catch (e) {
      if (mounted) {
        showToast(context, e.description ?? 'Could not record', error: true);
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _togglePause() async {
    final camera = _camera;
    if (camera == null || _busy || !_recording) return;
    setState(() => _busy = true);
    try {
      if (_paused) {
        await camera.resumeVideoRecording();
        _watch.start();
        _paused = false;
      } else {
        await camera.pauseVideoRecording();
        _watch.stop();
        _paused = true;
      }
    } on CameraException catch (e) {
      if (mounted) {
        showToast(
          context,
          e.description ?? 'Could not ${_paused ? 'resume' : 'pause'}',
          error: true,
        );
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _stop() async {
    final camera = _camera;
    if (camera == null || _busy || !_recording) return;
    setState(() => _busy = true);
    _ticker?.cancel();
    _watch.stop();
    try {
      final file = await camera.stopVideoRecording();
      _recording = false;
      _paused = false;
      final cropped = await saveRecording(file.path, _format);
      if (mounted) {
        showToast(
          context,
          cropped
              ? 'Saved to your gallery'
              : 'Could not crop to ${_format.label}. Full video saved.',
          error: !cropped,
        );
      }
    } catch (e) {
      _recording = false;
      _paused = false;
      debugPrint('Saving failed: $e');
      if (mounted) showToast(context, 'Could not save the video', error: true);
    }
    if (mounted) setState(() => _busy = false);
  }

  void _openScripts() => Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => const VideoSettingScreen()),
  );

  String get _elapsed {
    final s = _watch.elapsed.inSeconds;
    return '${(s ~/ 60).toString().padLeft(2, '0')}:'
        '${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_recording && !_busy,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            _preview(),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: _overlay(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _preview() {
    if (_error != null) {
      return Theme(
        data: ThemeData.dark(),
        child: MessageView(
          icon: Icons.videocam_off,
          title: 'Camera unavailable',
          message: _error,
          onAction: _openCamera,
        ),
      );
    }
    final camera = _camera;
    final size = camera?.value.previewSize;
    if (camera == null || size == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return Center(
      child: AspectRatio(
        aspectRatio: _format.ratio,
        child: ClipRect(
          child: FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: size.height,
              height: size.width,
              child: CameraPreview(camera),
            ),
          ),
        ),
      ),
    );
  }

  Widget _overlay() {
    return LayoutBuilder(
      builder: (context, box) => Column(
        children: [
          // Top frosted circular buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (Navigator.canPop(context) && !_recording)
                _glassCircleButton(
                  icon: Icons.chevron_left_rounded,
                  tooltip: 'Back',
                  onTap: () => Navigator.maybePop(context),
                )
              else
                const SizedBox(width: 44, height: 44),
              _glassCircleButton(
                icon: Icons.format_list_bulleted_rounded,
                tooltip: 'Video settings',
                onTap: _recording || _busy ? null : _openScripts,
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Floating Teleprompter Card
          SizedBox(
            height: box.maxHeight * 0.34,
            child: ScriptCard(video: _store.selected, index: _scene),
          ),
          const Spacer(),
          // Bottom Glass Control Dock
          _controls(),
        ],
      ),
    );
  }

  Widget _glassCircleButton({
    required IconData icon,
    required String tooltip,
    VoidCallback? onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Opacity(
          opacity: onTap == null ? 0.45 : 1.0,
          child: GlassSurface(
            shape: BoxShape.circle,
            blur: 14,
            tintOpacity: 0.18,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Icon(icon, color: Colors.white, size: 24),
            ),
          ),
        ),
      ),
    );
  }

  Widget _controls() {
    final locked = _recording || _busy;

    return GlassSurface(
      borderRadius: BorderRadius.circular(28),
      blur: 18,
      tintOpacity: 0.16,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Aspect ratio pill selector
          Row(
            children: [
              for (final format in VideoFormat.values)
                Expanded(
                  child: GestureDetector(
                    onTap: locked
                        ? null
                        : () => setState(() => _format = format),
                    child: AnimatedContainer(
                      duration: AppStyle.fast,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: format == _format
                            ? Colors.white
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        format.label,
                        style: TextStyle(
                          color: format == _format
                              ? Colors.black87
                              : Colors.white.withValues(
                                  alpha: locked ? 0.4 : 0.9,
                                ),
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),

          // Recording Timer Pill (shown while recording)
          AnimatedSwitcher(
            duration: AppStyle.fast,
            child: _recording
                ? Container(
                    key: const ValueKey('timer'),
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.15),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: _paused ? Colors.amber : AppStyle.danger,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _paused ? '$_elapsed PAUSED' : _elapsed,
                          style: TextStyle(
                            color: _paused
                                ? Colors.amber
                                : const Color(0xFFFF6B6B),
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox(key: ValueKey('empty'), height: 6),
          ),

          // Transport Controls Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _glassCircleButton(
                icon: Icons.chevron_left_rounded,
                tooltip: 'Previous scene',
                onTap: _scene > 0 ? () => setState(() => _scene--) : null,
              ),

              // Left Slot: Frosted Pause / Resume Button
              SizedBox(
                width: 52,
                child: _recording
                    ? Center(
                        child: Semantics(
                          button: true,
                          label: _paused
                              ? 'Resume recording'
                              : 'Pause recording',
                          child: GestureDetector(
                            onTap: _busy ? null : _togglePause,
                            child: GlassSurface(
                              shape: BoxShape.circle,
                              blur: 10,
                              tintOpacity: 0.22,
                              borderOpacity: 0.45,
                              child: SizedBox(
                                width: 52,
                                height: 52,
                                child: Icon(
                                  _paused
                                      ? Icons.play_arrow_rounded
                                      : Icons.pause_rounded,
                                  color: Colors.white,
                                  size: 28,
                                ),
                              ),
                            ),
                          ),
                        ),
                      )
                    : null,
              ),

              // Center Slot: Double-ringed Record / Stop Button
              Semantics(
                button: true,
                label: _recording ? 'Stop recording' : 'Start recording',
                child: GestureDetector(
                  onTap: _recording ? _stop : _start,
                  child: Container(
                    width: 76,
                    height: 76,
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.9),
                        width: 3,
                      ),
                    ),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: _busy
                          ? const SizedBox(
                              width: 26,
                              height: 26,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                              ),
                            )
                          : AnimatedContainer(
                              duration: AppStyle.fast,
                              width: _recording ? 24 : 30,
                              height: _recording ? 24 : 30,
                              decoration: BoxDecoration(
                                color: AppStyle.danger,
                                borderRadius: BorderRadius.circular(
                                  _recording ? 6 : 15,
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
              ),

              // Balances the pause slot so the record button stays centered.
              const SizedBox(width: 52),

              _glassCircleButton(
                icon: Icons.chevron_right_rounded,
                tooltip: 'Next scene',
                onTap: _scene < _sceneCount - 1
                    ? () => setState(() => _scene++)
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
