import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'db_service.dart';

/// Push notifications (Firebase Cloud Messaging), Android only for now.
///
/// After every login this phone's token is saved in the database
/// (fcmTokens/{uid}). The Cloud Function in functions/index.js uses it to send
/// a notification when a new message arrives. If Cloud Functions are not
/// deployed, nothing is sent and the app works exactly the same.
class PushService {
  static bool _started = false;
  static StreamSubscription<String>? _refresh;

  static void start() {
    if (_started || kIsWeb) return;
    _started = true;
    FirebaseAuth.instance.authStateChanges().listen((user) async {
      if (user == null) return;
      try {
        final m = FirebaseMessaging.instance;
        await m.requestPermission(); // Android 13+ asks the person once
        final token = await m.getToken();
        if (token != null) await Db.saveFcmToken(token);
        await _refresh?.cancel();
        _refresh = m.onTokenRefresh.listen(Db.saveFcmToken);
      } catch (_) {}
    });
  }
}
