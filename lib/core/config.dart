import 'package:flutter/material.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<ScaffoldMessengerState> messengerKey =
    GlobalKey<ScaffoldMessengerState>();

class AppConfig {
  static const String appName = 'J&J Messenger';

  /// Realtime Database url. Leave empty: `flutterfire configure` already puts it
  /// in lib/firebase_options.dart. Only fill it in (or pass
  /// --dart-define=FIREBASE_DATABASE_URL=https://...) when the app says it
  /// cannot find the database, for example
  /// https://jj-messenger-xxxxx-default-rtdb.asia-southeast1.firebasedatabase.app
  static const String databaseUrl =
      String.fromEnvironment('FIREBASE_DATABASE_URL');

  /// false = photos, voice messages and small files are kept in the Realtime
  ///         Database (no Firebase Storage / no credit card needed). Limit: about
  ///         700 KB per file.
  /// true  = use Firebase Storage (enable it in the console first, needs the
  ///         Blaze plan). Then files can be up to 25 MB.
  /// Or run with --dart-define=USE_FIREBASE_STORAGE=true
  /// Calls go directly phone to phone. Most networks work with the free Google
  /// STUN servers. Some mobile networks / offices block that: then a TURN server
  /// relays the call. Fill these in (or use --dart-define=TURN_URLS=...).
  /// Example urls: turn:your-turn-host:443?transport=tcp,turns:your-turn-host:443
  static const String turnUrls = String.fromEnvironment('TURN_URLS');
  static const String turnUsername = String.fromEnvironment('TURN_USERNAME');
  static const String turnCredential = String.fromEnvironment('TURN_CREDENTIAL');

  static const bool useStorage =
      bool.fromEnvironment('USE_FIREBASE_STORAGE', defaultValue: false);

  /// EmailJS: paste your 3 values below (replace PASTE_HERE) and a plain
  /// `flutter run` is enough, or pass them with --dart-define.
  /// EmailJS (sends the OTP and password emails straight from the app).
  /// Run with:
  ///   flutter run --dart-define=EMAILJS_SERVICE_ID=service_xxx
  ///               --dart-define=EMAILJS_TEMPLATE_ID=template_xxx
  ///               --dart-define=EMAILJS_PUBLIC_KEY=your_public_key
  static const String emailJsServiceId =
      String.fromEnvironment('EMAILJS_SERVICE_ID',
          defaultValue: 'service_v8pg5wa');
  static const String emailJsTemplateId =
      String.fromEnvironment('EMAILJS_TEMPLATE_ID',
          defaultValue: 'template_421nrag');
  static const String emailJsPublicKey =
      String.fromEnvironment('EMAILJS_PUBLIC_KEY',
          defaultValue: 'p1r-u7AhwOYDurOgK');

  /// true  = if the email cannot be sent (EmailJS not set up or wrong keys), the
  ///         app does NOT show an error: it shows the code on screen as a
  ///         clearly marked demo code so the whole flow still works.
  /// false = never show a code on screen; show the error instead (production).
  static const bool showCodeIfEmailFails = false;
}

class StickerDef {
  final String emoji;
  final String caption;
  const StickerDef(this.emoji, this.caption);
}

const List<StickerDef> kStickers = [
  StickerDef('😺', 'Hi!'),
  StickerDef('🐱', 'Love U'),
  StickerDef('🥰', 'Good Vibes'),
  StickerDef('😂', 'LOL'),
  StickerDef('🎉', 'Party!'),
  StickerDef('🔥', 'Fire'),
  StickerDef('👍', 'Nice!'),
  StickerDef('😴', 'Sleepy'),
  StickerDef('🤗', 'Hugs'),
  StickerDef('😎', 'Cool'),
  StickerDef('🙏', 'Thanks'),
  StickerDef('💪', 'Strong'),
];
