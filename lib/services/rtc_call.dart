import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' as rtc;
import '../core/config.dart';
import 'db_service.dart';

class _CallError implements Exception {
  final String message;
  _CallError(this.message);
  @override
  String toString() => message;
}

/// One live one-to-one voice / video call (WebRTC).
///
/// The audio and video travel directly between the two phones / browsers.
/// Firebase Realtime Database is only used to let them find each other
/// ("signaling"):
///
///   calls/{callId}                  callerId, calleeId, video, status, time,
///                                   offer{sdp,type}, answer{sdp,type},
///                                   callerIce/*, calleeIce/*, media/{uid}
///   incoming/{calleeUid}/{callId}   the "ring": callerId, callerName, video, time
///
/// status: ringing -> accepted -> ended   (or declined / missed / busy)
class RtcCall extends ChangeNotifier {
  /// true while a call screen is open on this device.
  static bool active = false;

  /// true while the "incoming call" screen is open.
  static bool ringing = false;

  final String callId;
  final String peerId;
  final bool video;
  final bool isCaller;

  RtcCall({
    required this.callId,
    required this.peerId,
    required this.video,
    required this.isCaller,
  });

  final rtc.RTCVideoRenderer localRenderer = rtc.RTCVideoRenderer();
  final rtc.RTCVideoRenderer remoteRenderer = rtc.RTCVideoRenderer();

  rtc.RTCPeerConnection? _pc;
  rtc.MediaStream? _local;
  final List<StreamSubscription<dynamic>> _subs = [];
  final List<rtc.RTCIceCandidate> _pendingRemote = [];
  bool _remoteSet = false;
  bool _answerApplied = false;
  bool _sawStatus = false;
  bool _disposed = false;
  bool _noCamera = false;
  Timer? _ticker;
  Timer? _ringTimeout;
  Timer? _dropTimer;

  // ---- What the screen shows ----
  String status = 'Starting…';
  String? error;
  bool connected = false;
  bool ended = false;
  bool muted = false;
  bool camOff = false;
  bool speaker = false;
  bool remoteVideoOn = false; // video is arriving from the other person
  bool peerCamOn = true; // the other person did not turn the camera off
  int seconds = 0;

  bool get canFlip => !kIsWeb && video && !camOff && !_noCamera;
  bool get canToggleSpeaker => !kIsWeb;

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  // ------------------------------------------------------------------
  // Start
  // ------------------------------------------------------------------
  Future<void> start() async {
    active = true;
    speaker = video;
    try {
      await localRenderer.initialize();
      await remoteRenderer.initialize();
      await _openMedia();
      await _createPeer();
      if (isCaller) {
        await _callerFlow();
      } else {
        await _calleeFlow();
      }
      _watchStatus();
      _watchPeerMedia();
      _publishMedia();
    } catch (e) {
      _fail(_friendly(e));
    }
  }

  String _friendly(Object e) {
    if (e is _CallError) return e.message;
    final t = e.toString();
    final l = t.toLowerCase();
    if (l.contains('notallowed') ||
        l.contains('permission') ||
        l.contains('denied')) {
      return 'The camera / microphone is blocked. Allow it in your browser or '
          'phone settings, then try again.';
    }
    if (l.contains('notfound') || l.contains('devicesnotfound')) {
      return 'No microphone or camera was found on this device.';
    }
    return 'Could not start the call: $t';
  }

  void _fail(String message) {
    if (ended) return;
    error = message;
    unawaited(_finish('failed', tell: isCaller ? 'ended' : 'declined', message: message));
  }

  // ------------------------------------------------------------------
  // Microphone / camera and the peer connection
  // ------------------------------------------------------------------
  Future<void> _openMedia() async {
    final audio = <String, dynamic>{
      'echoCancellation': true,
      'noiseSuppression': true,
      'autoGainControl': true,
    };
    rtc.MediaStream stream;
    try {
      stream = await rtc.navigator.mediaDevices.getUserMedia(<String, dynamic>{
        'audio': audio,
        'video': video ? <String, dynamic>{'facingMode': 'user'} : false,
      });
    } catch (e) {
      if (!video) rethrow;
      // No camera (or it is blocked): continue as a voice-only call.
      stream = await rtc.navigator.mediaDevices
          .getUserMedia(<String, dynamic>{'audio': audio, 'video': false});
      _noCamera = true;
      camOff = true;
    }
    _local = stream;
    localRenderer.srcObject = stream;
    _applySpeaker();
  }

  List<Map<String, dynamic>> _iceServers() {
    final list = <Map<String, dynamic>>[
      {
        'urls': [
          'stun:stun.l.google.com:19302',
          'stun:stun1.l.google.com:19302',
        ],
      },
    ];
    final turn = AppConfig.turnUrls
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (turn.isNotEmpty) {
      list.add({
        'urls': turn,
        'username': AppConfig.turnUsername,
        'credential': AppConfig.turnCredential,
      });
    }
    return list;
  }

  Future<void> _createPeer() async {
    final pc = await rtc.createPeerConnection(<String, dynamic>{
      'iceServers': _iceServers(),
      'sdpSemantics': 'unified-plan',
    });
    _pc = pc;
    final stream = _local!;
    for (final t in stream.getTracks()) {
      await pc.addTrack(t, stream);
    }

    pc.onIceCandidate = (rtc.RTCIceCandidate c) {
      final cand = c.candidate;
      if (cand == null || cand.isEmpty) return;
      Db.ref('calls/$callId/${isCaller ? 'callerIce' : 'calleeIce'}')
          .push()
          .set(<String, Object?>{
        'candidate': cand,
        'sdpMid': c.sdpMid,
        'sdpMLineIndex': c.sdpMLineIndex,
      }).catchError((Object _) {});
    };

    pc.onTrack = (rtc.RTCTrackEvent e) {
      if (e.streams.isNotEmpty) {
        remoteRenderer.srcObject = e.streams.first;
      }
      if (e.track.kind == 'video') remoteVideoOn = true;
      _changed();
    };

    pc.onConnectionState = (rtc.RTCPeerConnectionState s) {
      if (ended) return;
      if (s == rtc.RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
        _dropTimer?.cancel();
        _onConnected();
      } else if (s ==
          rtc.RTCPeerConnectionState.RTCPeerConnectionStateDisconnected) {
        status = 'Reconnecting…';
        _changed();
        _dropTimer?.cancel();
        _dropTimer = Timer(const Duration(seconds: 12), () {
          unawaited(_finish('failed',
              tell: 'ended', message: 'The connection was lost.'));
        });
      } else if (s == rtc.RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
        unawaited(_finish('failed',
            tell: 'ended',
            message: 'Could not connect. Your network may block calls '
                '(a TURN server is needed, see README).'));
      }
    };

    pc.onIceConnectionState = (rtc.RTCIceConnectionState s) {
      if (ended) return;
      if (s == rtc.RTCIceConnectionState.RTCIceConnectionStateConnected ||
          s == rtc.RTCIceConnectionState.RTCIceConnectionStateCompleted) {
        _dropTimer?.cancel();
        _onConnected();
      }
    };
  }

  void _onConnected() {
    if (connected) {
      if (status == 'Reconnecting…') {
        status = 'Connected';
        _changed();
      }
      return;
    }
    connected = true;
    status = 'Connected';
    _ringTimeout?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      seconds++;
      _changed();
    });
    _applySpeaker();
    _changed();
  }

  // ------------------------------------------------------------------
  // Signaling
  // ------------------------------------------------------------------
  Future<void> _callerFlow() async {
    status = 'Calling…';
    _changed();
    final ref = Db.ref('calls/$callId');
    final me = Db.userNow(Db.me);
    final now = DateTime.now().millisecondsSinceEpoch;

    // 1. the call record (must exist before the first ICE candidate is saved)
    await ref.set(<String, Object?>{
      'callerId': Db.me,
      'calleeId': peerId,
      'video': video,
      'status': 'ringing',
      'time': now,
    });

    // 2. offer
    final offer = await _pc!.createOffer(<String, dynamic>{
      'offerToReceiveAudio': true,
      'offerToReceiveVideo': video,
    });
    await _pc!.setLocalDescription(offer);
    await ref.update(<String, Object?>{
      'offer': {'sdp': offer.sdp, 'type': offer.type},
    });

    // 3. ring the other person
    await Db.ref('incoming/$peerId/$callId').set(<String, Object?>{
      'callerId': Db.me,
      'callerName': me?.name ?? 'Someone',
      'callerPhoto': me?.photoUrl ?? '',
      'video': video,
      'time': now,
    });

    // 4. wait for the answer and the other side's ICE candidates
    _listenIce('calleeIce');
    _subs.add(ref.child('answer').onValue.listen((e) async {
      final v = e.snapshot.value;
      if (v is! Map || _answerApplied) return;
      _answerApplied = true;
      try {
        await _pc?.setRemoteDescription(
            rtc.RTCSessionDescription('${v['sdp']}', '${v['type']}'));
        await _flushRemote();
        status = 'Connecting…';
        _changed();
      } catch (err) {
        _fail(_friendly(err));
      }
    }, onError: (Object _) {}));

    // 5. give up after 45 seconds
    _ringTimeout = Timer(const Duration(seconds: 45), () {
      if (!connected && !ended) {
        unawaited(_finish('missed', tell: 'missed', message: 'No answer'));
      }
    });
  }

  Future<void> _calleeFlow() async {
    status = 'Connecting…';
    _changed();
    final ref = Db.ref('calls/$callId');
    final snap = await ref.get();
    final v = snap.value;
    if (v is! Map) throw _CallError('This call is no longer available.');
    if ('${v['status']}' != 'ringing') {
      throw _CallError('This call has already ended.');
    }
    final offer = v['offer'];
    if (offer is! Map) throw _CallError('The call data is incomplete.');

    _listenIce('callerIce');
    await _pc!.setRemoteDescription(
        rtc.RTCSessionDescription('${offer['sdp']}', '${offer['type']}'));
    await _flushRemote();
    final answer = await _pc!.createAnswer(<String, dynamic>{
      'offerToReceiveAudio': true,
      'offerToReceiveVideo': video,
    });
    await _pc!.setLocalDescription(answer);
    await ref.update(<String, Object?>{
      'answer': {'sdp': answer.sdp, 'type': answer.type},
      'status': 'accepted',
    });
    unawaited(Db.ref('incoming/${Db.me}/$callId')
        .remove()
        .catchError((Object _) {}));
  }

  /// Candidates of the other side. They can arrive before the remote
  /// description is set, so they wait in [_pendingRemote] until then.
  void _listenIce(String child) {
    _subs.add(Db.ref('calls/$callId/$child').onChildAdded.listen((e) {
      final v = e.snapshot.value;
      if (v is! Map) return;
      final cand = rtc.RTCIceCandidate(
        '${v['candidate']}',
        v['sdpMid'] as String?,
        (v['sdpMLineIndex'] as num?)?.toInt(),
      );
      if (_remoteSet) {
        _pc?.addCandidate(cand).catchError((Object _) {});
      } else {
        _pendingRemote.add(cand);
      }
    }, onError: (Object _) {}));
  }

  Future<void> _flushRemote() async {
    _remoteSet = true;
    for (final c in _pendingRemote) {
      try {
        await _pc?.addCandidate(c);
      } catch (_) {}
    }
    _pendingRemote.clear();
  }

  void _watchStatus() {
    _subs.add(Db.ref('calls/$callId/status').onValue.listen((e) {
      if (ended) return;
      final s = e.snapshot.value;
      if (s == null) {
        // The record was removed: the other side is gone.
        if (_sawStatus) {
          unawaited(_finish('ended', message: 'Call ended'));
        }
        return;
      }
      _sawStatus = true;
      if (s == 'declined') {
        unawaited(_finish('declined', message: 'Call declined'));
      } else if (s == 'busy') {
        unawaited(_finish('missed', message: 'The user is busy'));
      } else if (s == 'ended' || s == 'missed') {
        unawaited(_finish('ended', message: 'Call ended'));
      }
    }, onError: (Object _) {}));
  }

  /// Camera / microphone state of the other person (so we can show their
  /// picture instead of a black screen when their camera is off).
  void _watchPeerMedia() {
    _subs.add(Db.ref('calls/$callId/media/$peerId').onValue.listen((e) {
      final v = e.snapshot.value;
      if (v is Map) {
        peerCamOn = v['cam'] == true;
        _changed();
      }
    }, onError: (Object _) {}));
  }

  void _publishMedia() {
    Db.ref('calls/$callId/media/${Db.me}').set(<String, Object?>{
      'cam': video && !camOff && !_noCamera,
      'mic': !muted,
    }).catchError((Object _) {});
  }

  // ------------------------------------------------------------------
  // Buttons
  // ------------------------------------------------------------------
  void toggleMute() {
    muted = !muted;
    for (final t in _local?.getAudioTracks() ?? <rtc.MediaStreamTrack>[]) {
      t.enabled = !muted;
    }
    _publishMedia();
    _changed();
  }

  void toggleCamera() {
    if (_local == null || _noCamera || !video) return;
    camOff = !camOff;
    for (final t in _local!.getVideoTracks()) {
      t.enabled = !camOff;
    }
    _publishMedia();
    _changed();
  }

  Future<void> flipCamera() async {
    if (!canFlip) return;
    final tracks = _local?.getVideoTracks() ?? <rtc.MediaStreamTrack>[];
    if (tracks.isEmpty) return;
    try {
      await rtc.Helper.switchCamera(tracks.first);
    } catch (_) {}
  }

  void toggleSpeaker() {
    speaker = !speaker;
    _applySpeaker();
    _changed();
  }

  void _applySpeaker() {
    if (kIsWeb) return;
    try {
      rtc.Helper.setSpeakerphoneOn(speaker).catchError((Object _) {});
    } catch (_) {}
  }

  /// The person pressed the red button.
  Future<void> hangUp() => _finish(
        'local',
        tell: connected ? 'ended' : (isCaller ? 'ended' : 'declined'),
        message: 'Call ended',
      );

  // ------------------------------------------------------------------
  // End
  // ------------------------------------------------------------------
  String _logStatus(String result) {
    if (connected) return 'answered';
    if (result == 'declined') return 'declined';
    return 'missed';
  }

  /// [tell] = the status written for the other side (null when we only
  /// learned that the call ended).
  Future<void> _finish(String result,
      {String? tell, required String message}) async {
    if (ended) return;
    ended = true;
    status = message;
    _ringTimeout?.cancel();
    _ticker?.cancel();
    _dropTimer?.cancel();
    _changed();

    if (tell != null) {
      try {
        await Db.ref('calls/$callId/status')
            .set(tell)
            .timeout(const Duration(seconds: 3));
      } catch (_) {}
    }
    Db.logCall(
      peerId: peerId,
      video: video,
      outgoing: isCaller,
      status: _logStatus(result),
      duration: seconds,
    );
    unawaited(Db.ref('incoming/${isCaller ? peerId : Db.me}/$callId')
        .remove()
        .catchError((Object _) {}));
    await _closeMedia();
    // The record stays a few seconds so the other side can read "ended".
    Future<void>.delayed(const Duration(seconds: 8), () {
      Db.ref('calls/$callId').remove().catchError((Object _) {});
    });
  }

  Future<void> _closeMedia() async {
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
    try {
      for (final t in _local?.getTracks() ?? <rtc.MediaStreamTrack>[]) {
        await t.stop();
      }
      await _local?.dispose();
    } catch (_) {}
    _local = null;
    try {
      await _pc?.close();
    } catch (_) {}
    _pc = null;
    if (!_disposed) {
      try {
        localRenderer.srcObject = null;
        remoteRenderer.srcObject = null;
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _disposed = true;
    active = false;
    if (!ended) {
      // The screen was closed (for example the app was closed): hang up.
      unawaited(_finish('local',
          tell: connected ? 'ended' : (isCaller ? 'ended' : 'declined'),
          message: 'Call ended'));
    }
    _ticker?.cancel();
    _ringTimeout?.cancel();
    _dropTimer?.cancel();
    try {
      localRenderer.dispose();
      remoteRenderer.dispose();
    } catch (_) {}
    super.dispose();
  }
}
