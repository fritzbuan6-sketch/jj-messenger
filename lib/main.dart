import 'dart:ui' show PlatformDispatcher;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'core/config.dart';
import 'firebase_options.dart';
import 'services/push_service.dart';
import 'core/theme.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'screens/splash_screen.dart';
import 'services/db_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Keep the app running: a problem in one widget shows a small message there
  // instead of a red screen, and errors outside widgets never stop the app.
  ErrorWidget.builder = (details) => _SoftError(details);
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Uncaught error: $error');
    return true;
  };
  // Firebase must start before anything else touches the database.
  try {
    await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform);
  } catch (e) {
    runApp(_FirebaseSetupNeeded(error: '$e'));
    return;
  }
  Db.init();
  await Db.loadAccounts();
  await Db.loadChats();
  await Db.restoreSession(); // Firebase keeps people signed in
  await ThemeController.load();
  PushService.start();
  runApp(const JJApp());
}

/// Shown instead of the app until `flutterfire configure` has been run.
class _FirebaseSetupNeeded extends StatelessWidget {
  final String error;
  const _FirebaseSetupNeeded({required this.error});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off, size: 56),
                    const SizedBox(height: 12),
                    const Text('Firebase is not set up yet',
                        style: TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 10),
                    const Text(
                        'Run firebase_setup.ps1 (Windows) or firebase_setup.sh '
                        '(Mac/Linux) in the project folder, then run the app again.\n\n'
                        'Or run this once:\n'
                        'dart pub global run flutterfire_cli:flutterfire configure',
                        textAlign: TextAlign.center),
                    const SizedBox(height: 14),
                    Text(error,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style:
                            const TextStyle(fontSize: 11, color: Colors.grey)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SoftError extends StatelessWidget {
  final FlutterErrorDetails details;
  const _SoftError(this.details);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.refresh, color: Colors.grey, size: 30),
              const SizedBox(height: 8),
              const Text('Something went wrong here.\nGo back and open it again.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey, fontSize: 14)),
              if (kDebugMode) ...[
                const SizedBox(height: 8),
                Text(details.exceptionAsString(),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.grey, fontSize: 11)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class JJApp extends StatelessWidget {
  const JJApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.mode,
      builder: (context, mode, _) => MaterialApp(
        title: AppConfig.appName,
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: mode,
        themeAnimationDuration: Duration.zero,
        navigatorKey: navigatorKey,
        scaffoldMessengerKey: messengerKey,
        builder: (context, child) {
          // Tell AppColors which palette is active before any screen builds.
          AppColors.dark = Theme.of(context).brightness == Brightness.dark;
          return child ?? const SizedBox.shrink();
        },
        home: const BootGate(),
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: Db.authStream(),
      initialData: false,
      builder: (context, snap) =>
          (snap.data ?? false) ? const HomeShell() : const LoginScreen(),
    );
  }
}

/// Shows the loading screen first, then fades into the app.
class BootGate extends StatefulWidget {
  const BootGate({super.key});

  @override
  State<BootGate> createState() => _BootGateState();
}

class _BootGateState extends State<BootGate> {
  bool _ready = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 600),
      child: _ready
          ? const AuthGate(key: ValueKey('app'))
          : SplashScreen(
              key: const ValueKey('splash'),
              onDone: () => setState(() => _ready = true),
            ),
    );
  }
}
