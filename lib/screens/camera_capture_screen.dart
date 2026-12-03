import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';

/// Live camera: take a selfie (front camera) or a picture (back camera).
/// Shows a preview of the shot so you can Retake or Send it.
/// Pops with the picture (XFile) when you tap Send, or with null if closed.
class CameraCaptureScreen extends StatefulWidget {
  const CameraCaptureScreen({super.key});

  @override
  State<CameraCaptureScreen> createState() => _CameraCaptureScreenState();
}

class _CameraCaptureScreenState extends State<CameraCaptureScreen>
    with WidgetsBindingObserver {
  CameraController? _cam;
  List<CameraDescription> _cams = [];
  CameraDescription? _desc;
  bool _starting = false;
  bool _taking = false;
  String? _error;
  XFile? _shot;
  Uint8List? _shotBytes;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cam?.dispose();
    super.dispose();
  }

  String _message(CameraException e) {
    final c = '${e.code} ${e.description}'.toLowerCase();
    if (c.contains('denied') ||
        c.contains('permission') ||
        c.contains('notallowed') ||
        c.contains('restricted')) {
      return 'Camera permission is blocked. Allow the camera in your browser '
          'or phone settings, then tap Try again.';
    }
    if (c.contains('nocamera') || c.contains('notfound')) {
      return 'No camera was found on this device.';
    }
    return e.description ?? 'The camera could not be started.';
  }

  Future<void> _start([CameraDescription? want]) async {
    if (_starting) return;
    _starting = true;
    if (mounted) setState(() => _error = null);
    try {
      if (_cams.isEmpty) _cams = await availableCameras();
      if (_cams.isEmpty) {
        throw CameraException('noCamera', 'No camera was found on this device.');
      }
      // Selfie camera first.
      final desc = want ??
          _desc ??
          _cams.firstWhere((c) => c.lensDirection == CameraLensDirection.front,
              orElse: () => _cams.first);
      final c = CameraController(desc, ResolutionPreset.high, enableAudio: false);
      await c.initialize();
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() {
        _cam = c;
        _desc = desc;
      });
    } on CameraException catch (e) {
      if (mounted) setState(() => _error = _message(e));
    } catch (_) {
      if (mounted) setState(() => _error = 'The camera could not be started.');
    } finally {
      _starting = false;
    }
  }

  Future<void> _stop() async {
    final c = _cam;
    if (c == null) return;
    if (mounted) setState(() => _cam = null);
    await WidgetsBinding.instance.endOfFrame;
    await c.dispose();
  }

  Future<void> _flip() async {
    if (_cams.length < 2 || _starting || _taking) return;
    final next = _cams.firstWhere(
        (c) => c.lensDirection != _desc?.lensDirection,
        orElse: () => _cams.first);
    await _stop();
    await _start(next);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _stop();
    } else if (state == AppLifecycleState.resumed && _cam == null) {
      _start();
    }
  }

  Future<void> _take() async {
    final c = _cam;
    if (c == null || !c.value.isInitialized || _taking) return;
    setState(() => _taking = true);
    try {
      final f = await c.takePicture();
      final bytes = await f.readAsBytes();
      if (!mounted) return;
      setState(() {
        _shot = f;
        _shotBytes = bytes;
      });
    } on CameraException catch (e) {
      if (mounted) setState(() => _error = e.description ?? 'Could not take the picture.');
    } finally {
      if (mounted) setState(() => _taking = false);
    }
  }

  Widget _preview(CameraController c) {
    final landscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final ar = landscape ? c.value.aspectRatio : 1 / c.value.aspectRatio;
    return ClipRect(
      child: SizedBox.expand(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(width: 400, height: 400 / ar, child: CameraPreview(c)),
        ),
      ),
    );
  }

  Widget _roundButton(IconData icon, VoidCallback? onTap, {String? tooltip}) =>
      Material(
        color: Colors.black45,
        shape: const CircleBorder(),
        child: IconButton(
          tooltip: tooltip,
          icon: Icon(icon, color: Colors.white),
          onPressed: onTap,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final c = _cam;
    final ready = c != null && c.value.isInitialized;
    final reviewing = _shotBytes != null;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (reviewing)
            Image.memory(_shotBytes!, fit: BoxFit.contain)
          else if (ready)
            _preview(c)
          else
            Center(
              child: _error == null
                  ? const CircularProgressIndicator(color: Colors.white)
                  : Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.videocam_off,
                              color: Colors.white54, size: 52),
                          const SizedBox(height: 12),
                          Text(_error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 15)),
                          const SizedBox(height: 12),
                          FilledButton(
                              onPressed: () => _start(),
                              child: const Text('Try again')),
                        ],
                      ),
                    ),
            ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Row(
                    children: [
                      _roundButton(Icons.close,
                          () => Navigator.pop(context), tooltip: 'Close'),
                      const Spacer(),
                      if (!reviewing && ready && _cams.length > 1)
                        _roundButton(Icons.flip_camera_android, _flip,
                            tooltip: 'Switch camera'),
                    ],
                  ),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.only(bottom: 28),
                  child: reviewing
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: const BorderSide(color: Colors.white70),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 22, vertical: 14)),
                              onPressed: () => setState(() {
                                _shot = null;
                                _shotBytes = null;
                              }),
                              icon: const Icon(Icons.refresh),
                              label: const Text('Retake'),
                            ),
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.blue,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 28, vertical: 14)),
                              onPressed: () => Navigator.pop(context, _shot),
                              icon: const Icon(Icons.send),
                              label: const Text('Send'),
                            ),
                          ],
                        )
                      : InkWell(
                          onTap: ready ? _take : null,
                          borderRadius: BorderRadius.circular(40),
                          child: Container(
                            width: 76,
                            height: 76,
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 4)),
                            child: Container(
                              decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: ready ? Colors.white : Colors.white30),
                              child: _taking
                                  ? const Padding(
                                      padding: EdgeInsets.all(18),
                                      child: CircularProgressIndicator(
                                          strokeWidth: 3),
                                    )
                                  : null,
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
