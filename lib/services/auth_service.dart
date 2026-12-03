import 'db_service.dart';
import 'email_service.dart';
import 'otp_service.dart';

/// Accounts live in Firebase Authentication now (see Db).
class AuthService {
  static Future<void> login(String email, String password) =>
      Db.signIn(email, password);

  /// Creating an account REQUIRES the 6-digit email code (see OtpService).
  /// Only after the code is correct is the Firebase account created.
  static Future<void> register(String name, String email, String password,
      {Map<String, String> profile = const {}}) async {
    if (!OtpService.consumeVerified(email)) {
      throw AuthException('Please verify your email with the 6-digit code first.');
    }
    await Db.signUp(name, email, password, profile: profile);
  }

  /// Forgot password: Firebase emails a reset link to the account's address.
  static Future<void> sendPasswordReset(String email) =>
      Db.sendPasswordReset(email);

  /// Old "type a new password after the code" step. Firebase cannot set the
  /// password of someone who is not logged in, so the reset link is used
  /// instead (see [sendPasswordReset]).
  static Future<void> resetPassword(String email, String newPassword) async {
    throw AuthException(
        'Please use the password reset link that was sent to your email.');
  }

  static Future<void> changePassword(String current, String next) =>
      Db.changePassword(current, next);

  static Future<void> logout() async => Db.signOut();

  static String friendlyError(Object e) {
    if (e is AuthException) return e.message;
    if (e is EmailException) return e.message;
    return e.toString();
  }
}
