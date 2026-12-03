import 'dart:async';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import '../core/config.dart';
import '../models/models.dart';
import '../screens/incoming_call_screen.dart';
import 'db_service.dart';
import 'rtc_call.dart';

/// Listens for people calling me. Started by HomeShell after login.
///
/// The caller writes incoming/{myUid}/{callId}; this opens the "Incoming call"
/// screen. (When the app is closed, the push notification from the Cloud
/// Function brings the person back to the app and the call is still ringing.)
class CallService {
  static StreamSubscription<DatabaseEvent>? _sub;
  static final Set<String> _seen = {};

  static void start() {
    stop();
    final me = Db.me;
    if (me.isEmpty) return;
    _sub = Db.ref('incoming/$me')
        .onChildAdded
        .listen(_onInvite, onError: (Object _) {});
  }

  static void stop() {
    _sub?.cancel();
    _sub = null;
    _seen.clear();
  }

  static void _onInvite(DatabaseEvent e) {
    final callId = e.snapshot.key;
    final v = e.snapshot.value;
    if (callId == null || v is! Map || !_seen.add(callId)) return;

    final inRef = Db.ref('incoming/${Db.me}/$callId');
    final time = (v['time'] as num?)?.toInt() ?? 0;
    final age = DateTime.now().millisecondsSinceEpoch - time;
    if (age > 120000) {
      // an old, forgotten ring
      inRef.remove().catchError((Object _) {});
      return;
    }
    if (RtcCall.active || RtcCall.ringing) {
      // already busy: tell the caller
      Db.ref('calls/$callId/status').set('busy').catchError((Object _) {});
      inRef.remove().catchError((Object _) {});
      return;
    }
    final invite = CallInvite(
      callerId: '${v['callerId'] ?? ''}',
      callerName: '${v['callerName'] ?? 'Unknown'}',
      callerPhoto: '${v['callerPhoto'] ?? ''}',
      channel: callId,
      video: v['video'] == true,
      status: 'ringing',
      time: time,
    );
    navigatorKey.currentState?.push(MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => IncomingCallScreen(invite: invite),
    ));
  }
}
