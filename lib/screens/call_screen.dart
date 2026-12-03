import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../services/db_service.dart';
import '../widgets/common.dart';

/// Call screen. The connection to the other person is simulated (no calling
/// backend yet), but on VIDEO calls YOUR REAL CAMERA is shown:
///  - big picture = your camera, small picture = the other person,
///  - tap the small picture to swap them,
///  - Video button turns the camera on/off, Flip switches front/back camera.
class CallScreen extends StatefulWidget {
  final String peerId;
  final String peerName;
  final String peerPhoto;
  final bool video;
  final bool isCaller;

  /// Set for group calls: every member of the group (simulated joining).
  final List<String>? groupMembers;

  const CallScreen({
    super.key,
    required this.peerId,
    required this.peerName,
    required this.peerPhoto,
    required this.video,
    required this.isCaller,
    this.groupMembers,
  });

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> with WidgetsBindingObserver {
  bool _muted = false;
  bool _speaker = false;
  bool _camOff = false;
  bool _connected = false;
  bool _ended = false;
  int _seconds = 0;
  String _status = '';
  Timer? _connectTimer;
  Timer? _ticker;

  // Camera
  CameraController? _cam;
  List<CameraDescription> _cams = [];
  CameraDescription? _camDesc;
  bool _camBusy = false;
  String? _camError;
  final Set<String> _joined = {}; // group call: who has picked up
  final List<Timer> _joinTimers = [];
  bool get _group => widget.groupMembers != null;
  String get _chatId => widget.peerId.replaceFirst('group:', '');
  bool _swapped = false; // false: my camera is big, true: the other person is big

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _speaker = widget.video;
    _status = widget.isCaller
        ? (widget.groupMembers != null ? 'Calling the group…' : 'Calling…')
        : 'Connecting…';
    if (widget.video) _startCamera();
    _connectTimer = Timer(
      Duration(milliseconds: widget.isCaller ? 2500 : 700),
      () {
        if (!mounted) return;
        setState(() {
          _connected = true;
          _status = 'Connected';
        });
        if (_group) _simulateJoins();
        _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
          if (mounted) setState(() => _seconds++);
        });
      },
    );
  }

  /// The other members pick up one after another (simulated, no backend yet).
  void _simulateJoins() {
    final others = widget.groupMembers!.where((m) => m != Db.me).toList();
    for (var i = 0; i < others.length; i++) {
      _joinTimers.add(Timer(Duration(milliseconds: 500 + i * 900), () {
        if (mounted && !_ended) setState(() => _joined.add(others[i]));
      }));
    }
  }

  // ---------------- Camera ----------------
  String _camMessage(CameraException e) {
    final c = '${e.code} ${e.description}'.toLowerCase();
    if (c.contains('denied') ||
        c.contains('permission') ||
        c.contains('notallowed') ||
        c.contains('restricted')) {
      return 'Camera permission is blocked. Allow the camera in your browser '
          'or phone settings, then tap Retry.';
    }
    if (c.contains('nocamera') ||
        c.contains('notfound') ||
        c.contains('cameranotfound')) {
      return 'No camera was found on this device.';
    }
    return e.description ?? 'The camera could not be started.';
  }

  Future<void> _startCamera([CameraDescription? want]) async {
    if (_camBusy || _ended) return;
    _camBusy = true;
    if (mounted) setState(() => _camError = null);
    try {
      if (_cams.isEmpty) _cams = await availableCameras();
      if (_cams.isEmpty) {
        throw CameraException('noCamera', 'No camera was found on this device.');
      }
      final desc = want ??
          _camDesc ??
          _cams.firstWhere((c) => c.lensDirection == CameraLensDirection.front,
              orElse: () => _cams.first);
      final c = CameraController(desc, ResolutionPreset.medium,
          enableAudio: false);
      await c.initialize();
      if (!mounted || _camOff || _ended) {
        await c.dispose();
        return;
      }
      setState(() {
        _cam = c;
        _camDesc = desc;
      });
    } on CameraException catch (e) {
      if (mounted) setState(() => _camError = _camMessage(e));
    } catch (_) {
      if (mounted) setState(() => _camError = 'The camera could not be started.');
    } finally {
      _camBusy = false;
    }
  }

  Future<void> _stopCamera() async {
    final c = _cam;
    if (c == null) return;
    if (mounted) setState(() => _cam = null);
    await WidgetsBinding.instance.endOfFrame;
    await c.dispose();
  }

  Future<void> _toggleCam() async {
    if (_camOff) {
      setState(() => _camOff = false);
      await _startCamera();
    } else {
      setState(() => _camOff = true);
      await _stopCamera();
    }
  }

  Future<void> _flipCam() async {
    if (_cams.length < 2 || _camBusy || _camOff) return;
    final current = _camDesc;
    final next = _cams.firstWhere(
        (c) => c.lensDirection != current?.lensDirection,
        orElse: () => _cams.first);
    await _stopCamera();
    await _startCamera(next);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!widget.video || _ended) return;
    if (state == AppLifecycleState.paused) {
      _stopCamera();
    } else if (state == AppLifecycleState.resumed && !_camOff && _cam == null) {
      _startCamera();
    }
  }

  // ---------------- Call ----------------
  void _logOnce() {
    if (_ended) return;
    _ended = true;
    _connectTimer?.cancel();
    _ticker?.cancel();
    for (final t in _joinTimers) {
      t.cancel();
    }
    Db.logCall(
      peerId: widget.peerId,
      video: widget.video,
      outgoing: widget.isCaller,
      status: _connected ? 'answered' : 'missed',
      duration: _seconds,
    );
  }

  Future<void> _end() async {
    if (_ended) return;
    setState(() => _status = 'Call ended');
    _logOnce();
    await _stopCamera();
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _logOnce();
    _cam?.dispose();
    super.dispose();
  }

  // ---------------- Views ----------------
  Widget _camFill(CameraController c) {
    final landscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final ar = landscape ? c.value.aspectRatio : 1 / c.value.aspectRatio;
    return ClipRect(
      child: SizedBox.expand(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: 400,
            height: 400 / ar,
            child: CameraPreview(c),
          ),
        ),
      ),
    );
  }

  Widget _camPlaceholder({required bool small}) {
    final text = _camOff ? 'Your camera is off' : (_camError ?? 'Starting camera…');
    return Container(
      color: const Color(0xFF1D2939),
      alignment: Alignment.center,
      padding: EdgeInsets.all(small ? 6 : 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.videocam_off,
              color: Colors.white54, size: small ? 28 : 46),
          if (!small) ...[
            const SizedBox(height: 10),
            Text(text,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 14)),
            if (_camError != null && !_camOff)
              TextButton(
                  onPressed: () => _startCamera(),
                  child: const Text('Retry')),
          ],
        ],
      ),
    );
  }

  /// My own camera (or a placeholder when it is off / not ready).
  Widget _selfView({required bool small}) {
    final c = _cam;
    if (!_camOff && c != null && c.value.isInitialized) return _camFill(c);
    return _camPlaceholder(small: small);
  }

  Widget _peerSmall() => Container(
        color: const Color(0xFF1D2939),
        alignment: Alignment.center,
        child: UserAvatar(
            photoUrl: widget.peerPhoto, name: widget.peerName, radius: 32),
      );

  // ---------------- Group call ----------------
  List<Widget> _groupHeaderAndGrid() => [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
          child: Column(
            children: [
              Text(widget.peerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(
                  _connected
                      ? '${_joined.length + 1} in call · ${formatDuration(_seconds)}'
                      : _status,
                  style: const TextStyle(color: Colors.white70, fontSize: 15)),
            ],
          ),
        ),
        Expanded(child: _groupGrid()),
      ];

  Widget _groupGrid() {
    final others = widget.groupMembers!.where((m) => m != Db.me).toList();
    final tiles = <Widget>[_myTile(), for (final id in others) _memberTile(id)];
    return LayoutBuilder(builder: (c, box) {
      final cols = tiles.length <= 2 ? 1 : 2;
      final rows = (tiles.length / cols).ceil();
      const gap = 8.0, pad = 12.0;
      final w = (box.maxWidth - pad * 2 - gap * (cols - 1)) / cols;
      var h = (box.maxHeight - 16 - gap * (rows - 1)) / rows;
      if (h < 150) h = 150;
      final ratio = (w / h).clamp(0.6, 2.2).toDouble();
      return GridView.count(
        crossAxisCount: cols,
        mainAxisSpacing: gap,
        crossAxisSpacing: gap,
        padding: const EdgeInsets.fromLTRB(pad, 8, pad, 8),
        childAspectRatio: ratio,
        children: tiles,
      );
    });
  }

  Widget _tileFrame(
      {required Widget child, required String label, bool micOff = false}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          Positioned(
            left: 10,
            right: 10,
            bottom: 8,
            child: Row(
              children: [
                Flexible(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                        color: Colors.black45,
                        borderRadius: BorderRadius.circular(10)),
                    child: Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600)),
                  ),
                ),
                if (micOff)
                  const Padding(
                    padding: EdgeInsets.only(left: 6),
                    child: Icon(Icons.mic_off, size: 16, color: Colors.white),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatarTile(Widget avatar, {String? note, IconData? noteIcon}) =>
      Container(
        color: const Color(0xFF1D2939),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            avatar,
            if (note != null) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (noteIcon != null)
                    Icon(noteIcon, size: 14, color: Colors.white60),
                  if (noteIcon != null) const SizedBox(width: 4),
                  Flexible(
                    child: Text(note,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white60, fontSize: 12)),
                  ),
                ],
              ),
            ],
          ],
        ),
      );

  /// My own tile: my REAL camera on video calls.
  Widget _myTile() {
    final c = _cam;
    final cameraReady =
        widget.video && !_camOff && c != null && c.value.isInitialized;
    Widget content;
    if (cameraReady) {
      content = _camFill(c!);
    } else {
      String? note;
      IconData? icon;
      if (widget.video && _camOff) {
        note = 'Camera off';
        icon = Icons.videocam_off;
      } else if (widget.video && _camError != null) {
        note = 'Camera unavailable';
        icon = Icons.videocam_off;
      } else if (widget.video) {
        note = 'Starting camera…';
      }
      content = _avatarTile(
        UserBuilder(
          uid: Db.me,
          builder: (c, u) => UserAvatar(
              photoUrl: u?.photoUrl ?? '', name: u?.name ?? '', radius: 34),
        ),
        note: note,
        noteIcon: icon,
      );
    }
    return _tileFrame(child: content, label: 'You', micOff: _muted);
  }

  Widget _memberTile(String id) {
    final joined = _joined.contains(id);
    return UserBuilder(
      uid: id,
      builder: (c, u) {
        final name = Db.nicknameFor(_chatId, id) ?? u?.name ?? '...';
        return _tileFrame(
          label: name,
          child: _avatarTile(
            UserAvatar(
                photoUrl: u?.photoUrl ?? '', name: u?.name ?? '?', radius: 34),
            note: joined
                ? (widget.video ? 'Joined' : 'On the call')
                : (_connected ? 'Ringing…' : 'Calling…'),
            noteIcon: joined ? Icons.check_circle : null,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    final cameraBig = widget.video && !_swapped && !_group;
    return Scaffold(
      backgroundColor: const Color(0xFF101828),
      body: Stack(
        children: [
          Positioned.fill(
            child: Container(
                decoration: const BoxDecoration(gradient: AppColors.backdrop)),
          ),
          if (cameraBig) Positioned.fill(child: _selfView(small: false)),
          if (cameraBig)
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black54,
                        Colors.transparent,
                        Colors.transparent,
                        Colors.black54,
                      ],
                      stops: [0, 0.22, 0.68, 1],
                    ),
                  ),
                ),
              ),
            ),
          SafeArea(
            child: Column(
              children: [
                if (_group)
                  ..._groupHeaderAndGrid()
                else if (cameraBig)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 130, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.peerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800)),
                          const SizedBox(height: 2),
                          Text(_connected ? formatDuration(_seconds) : _status,
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 15)),
                        ],
                      ),
                    ),
                  )
                else ...[
                  const SizedBox(height: 64),
                  UserAvatar(
                      photoUrl: widget.peerPhoto,
                      name: widget.peerName,
                      radius: 70),
                  const SizedBox(height: 20),
                  Text(widget.peerName,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(_connected ? formatDuration(_seconds) : _status,
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 16)),
                ],
                if (!_group) const Spacer(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _ctrlButton(_muted ? Icons.mic_off : Icons.mic, 'Mute',
                          _muted, () => setState(() => _muted = !_muted)),
                      if (widget.video)
                        _ctrlButton(
                            _camOff ? Icons.videocam_off : Icons.videocam,
                            'Video',
                            _camOff,
                            _toggleCam),
                      if (widget.video && _cams.length > 1 && !_camOff)
                        _ctrlButton(Icons.flip_camera_android, 'Flip', false,
                            _flipCam),
                      _ctrlButton(
                          _speaker ? Icons.volume_up : Icons.volume_down,
                          'Speaker',
                          _speaker,
                          () => setState(() => _speaker = !_speaker)),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                InkWell(
                  onTap: _end,
                  borderRadius: BorderRadius.circular(40),
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: const BoxDecoration(
                        color: Color(0xFFE53935), shape: BoxShape.circle),
                    child: const Icon(Icons.call_end,
                        color: Colors.white, size: 34),
                  ),
                ),
                const SizedBox(height: 36),
              ],
            ),
          ),
          if (widget.video && !_group)
            Positioned(
              top: MediaQuery.of(context).padding.top + 12,
              right: 14,
              width: 104,
              height: 150,
              child: GestureDetector(
                onTap: () => setState(() => _swapped = !_swapped),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white38, width: 1.5),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14.5),
                    child: _swapped ? _selfView(small: true) : _peerSmall(),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _ctrlButton(
      IconData icon, String label, bool active, VoidCallback onTap) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(32),
          child: Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active ? Colors.white : Colors.white24,
            ),
            child: Icon(icon,
                color: active ? AppColors.deepBlue : Colors.white, size: 26),
          ),
        ),
        const SizedBox(height: 6),
        Text(label,
            style: const TextStyle(color: Colors.white, fontSize: 12.5)),
      ],
    );
  }
}
