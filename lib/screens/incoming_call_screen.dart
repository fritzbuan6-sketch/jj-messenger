import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/db_service.dart';
import '../widgets/common.dart';
import '../services/rtc_call.dart';
import 'live_call_screen.dart';

class IncomingCallScreen extends StatefulWidget {
  final CallInvite invite;
  const IncomingCallScreen({super.key, required this.invite});

  @override
  State<IncomingCallScreen> createState() => _IncomingCallScreenState();
}

class _IncomingCallScreenState extends State<IncomingCallScreen> {
  Timer? _buzz;
  Timer? _timeout;
  StreamSubscription<dynamic>? _statusSub;
  bool _handled = false;

  String get _callId => widget.invite.channel;

  @override
  void initState() {
    super.initState();
    RtcCall.ringing = true;
    // The caller hung up (or the call no longer exists): close this screen.
    _statusSub = Db.ref('calls/$_callId/status').onValue.listen((e) {
      final s = e.snapshot.value;
      if (_handled) return;
      if (s != 'ringing' && s != 'accepted') _finish('missed', tell: false);
    }, onError: (Object _) => _finish('missed', tell: false));
    HapticFeedback.vibrate();
    _buzz = Timer.periodic(
        const Duration(milliseconds: 1500), (_) => HapticFeedback.vibrate());
    _timeout = Timer(
        const Duration(seconds: 40), () => _finish('missed', tell: false));
  }

  @override
  void dispose() {
    RtcCall.ringing = false;
    _statusSub?.cancel();
    _buzz?.cancel();
    _timeout?.cancel();
    super.dispose();
  }

  void _finish(String status, {bool tell = true}) {
    if (_handled) return;
    _handled = true;
    if (tell) {
      Db.ref('calls/$_callId/status')
          .set(status == 'declined' ? 'declined' : 'missed')
          .catchError((Object _) {});
    }
    Db.ref('incoming/${Db.me}/$_callId').remove().catchError((Object _) {});
    Db.logCall(
      peerId: widget.invite.callerId,
      video: widget.invite.video,
      outgoing: false,
      status: status,
      duration: 0,
    );
    if (mounted) Navigator.of(context).maybePop();
  }

  void _accept() {
    if (_handled) return;
    _handled = true;
    RtcCall.ringing = false;
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => LiveCallScreen(
        callId: _callId,
        peerId: widget.invite.callerId,
        peerName: widget.invite.callerName,
        peerPhoto: widget.invite.callerPhoto,
        video: widget.invite.video,
        isCaller: false,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    final inv = widget.invite;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backdrop),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 60),
              Text(inv.video ? 'Incoming video call' : 'Incoming voice call',
                  style: const TextStyle(color: Colors.white70, fontSize: 16)),
              const SizedBox(height: 36),
              UserAvatar(
                  photoUrl: inv.callerPhoto, name: inv.callerName, radius: 72),
              const SizedBox(height: 22),
              Text(inv.callerName,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              const Text('J&J Messenger', style: TextStyle(color: Colors.white60)),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 48),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _roundButton(const Color(0xFFE53935), Icons.call_end,
                        'Decline', () => _finish('declined')),
                    _roundButton(const Color(0xFF2ECC71),
                        inv.video ? Icons.videocam : Icons.call, 'Accept', _accept),
                  ],
                ),
              ),
              const SizedBox(height: 64),
            ],
          ),
        ),
      ),
    );
  }

  Widget _roundButton(
      Color color, IconData icon, String label, VoidCallback onTap) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(40),
          child: Container(
            width: 74,
            height: 74,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Icon(icon, color: Colors.white, size: 34),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(color: Colors.white)),
      ],
    );
  }
}
