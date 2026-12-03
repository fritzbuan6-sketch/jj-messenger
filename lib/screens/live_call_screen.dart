import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' as rtc;
import '../core/theme.dart';
import '../core/utils.dart';
import '../services/rtc_call.dart';
import '../widgets/common.dart';

/// A real one-to-one voice / video call (WebRTC). The caller opens it from
/// startCall(), the person who is called opens it from IncomingCallScreen.
class LiveCallScreen extends StatefulWidget {
  final String callId;
  final String peerId;
  final String peerName;
  final String peerPhoto;
  final bool video;
  final bool isCaller;

  const LiveCallScreen({
    super.key,
    required this.callId,
    required this.peerId,
    required this.peerName,
    required this.peerPhoto,
    required this.video,
    required this.isCaller,
  });

  @override
  State<LiveCallScreen> createState() => _LiveCallScreenState();
}

class _LiveCallScreenState extends State<LiveCallScreen> {
  late final RtcCall _call;
  bool _swapped = false;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _call = RtcCall(
      callId: widget.callId,
      peerId: widget.peerId,
      video: widget.video,
      isCaller: widget.isCaller,
    );
    _call.addListener(_onChange);
    _call.start();
  }

  void _onChange() {
    if (_call.ended && !_closing) {
      _closing = true;
      // Leave the message ("Call ended", "No answer" ...) visible for a moment.
      final wait = _call.error != null ? 2500 : 1200;
      Future<void>.delayed(Duration(milliseconds: wait), () {
        if (mounted) Navigator.of(context).pop();
      });
    }
  }

  @override
  void dispose() {
    _call.removeListener(_onChange);
    _call.dispose();
    super.dispose();
  }

  // ---------------- Views ----------------
  Widget _avatarBox() => Container(
        color: const Color(0xFF1D2939),
        alignment: Alignment.center,
        child: UserAvatar(
            photoUrl: widget.peerPhoto, name: widget.peerName, radius: 32),
      );

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _call.hangUp();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF101828),
        body: ListenableBuilder(
          listenable: _call,
          builder: (context, _) => _body(context),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final c = _call;
    final remoteShown = widget.video && c.remoteVideoOn && c.peerCamOn;

    final remote = rtc.RTCVideoView(c.remoteRenderer,
        objectFit: rtc.RTCVideoViewObjectFit.RTCVideoViewObjectFitCover);
    final local = rtc.RTCVideoView(c.localRenderer,
        mirror: true,
        objectFit: rtc.RTCVideoViewObjectFit.RTCVideoViewObjectFitCover);

    // Big picture and small picture (tap the small one to swap).
    Widget? big;
    Widget? small;
    if (widget.video) {
      if (_swapped) {
        big = local;
        small = remoteShown ? remote : _avatarBox();
      } else {
        big = remoteShown ? remote : null;
        small = local;
      }
    }
    // The remote view must exist (even tiny) so its sound plays on the web.
    final remoteInTree = widget.video && remoteShown;

    final statusText = c.connected ? formatDuration(c.seconds) : c.status;
    final videoLayout = widget.video && big != null;

    return Stack(
      children: [
        Positioned.fill(
          child: Container(
              decoration: const BoxDecoration(gradient: AppColors.backdrop)),
        ),
        if (videoLayout) Positioned.fill(child: big!),
        if (videoLayout)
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
        if (!remoteInTree)
          Positioned(left: 0, top: 0, width: 2, height: 2, child: remote),
        SafeArea(
          child: Column(
            children: [
              if (videoLayout)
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
                        Text(statusText,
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
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Text(statusText,
                      textAlign: TextAlign.center,
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 16)),
                ),
                if (widget.video && !c.peerCamOn && c.connected)
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Text('Their camera is off',
                        style: TextStyle(color: Colors.white54, fontSize: 13)),
                  ),
              ],
              const Spacer(),
              if (c.error == null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _ctrlButton(c.muted ? Icons.mic_off : Icons.mic, 'Mute',
                          c.muted, c.toggleMute),
                      if (widget.video)
                        _ctrlButton(
                            c.camOff ? Icons.videocam_off : Icons.videocam,
                            'Video',
                            c.camOff,
                            c.toggleCamera),
                      if (c.canFlip)
                        _ctrlButton(Icons.flip_camera_android, 'Flip', false,
                            c.flipCamera),
                      if (c.canToggleSpeaker)
                        _ctrlButton(
                            c.speaker ? Icons.volume_up : Icons.volume_down,
                            'Speaker',
                            c.speaker,
                            c.toggleSpeaker),
                    ],
                  ),
                ),
              const SizedBox(height: 28),
              InkWell(
                onTap: c.ended ? null : c.hangUp,
                borderRadius: BorderRadius.circular(40),
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: const BoxDecoration(
                      color: Color(0xFFE53935), shape: BoxShape.circle),
                  child:
                      const Icon(Icons.call_end, color: Colors.white, size: 34),
                ),
              ),
              const SizedBox(height: 36),
            ],
          ),
        ),
        if (widget.video && small != null)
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
                  child: small,
                ),
              ),
            ),
          ),
      ],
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
