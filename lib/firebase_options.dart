// PLACEHOLDER FILE.
//
// `flutterfire configure` REPLACES this whole file with the real settings of
// your Firebase project (run firebase_setup.ps1 / firebase_setup.sh, or the
// command written in README.md). Until then the app shows a "Firebase is not
// set up yet" screen instead of crashing.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => throw UnsupportedError(
      'Firebase is not set up yet. Run: dart pub global run flutterfire_cli:flutterfire configure');
}
