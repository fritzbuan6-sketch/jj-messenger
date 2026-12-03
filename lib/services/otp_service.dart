import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';

class OtpResult {
  final bool ok;
  final String message;
  const OtpResult(this.ok, this.message);
}

class _OtpEntry {
  String hash;
  final DateTime issuedAt;
  final DateTime expires;
  int attempts = 0;
  DateTime? verifiedUntil;
  _OtpEntry(this.hash, this.issuedAt, this.expires);
}

/// OTP (one-time password) logic. It is used ONLY when creating an account.
/// (Forgot password does not use an OTP: it emails the user directly.)
///
/// HOW IT WORKS
///  1. generate()   makes a random 6-digit code (Random.secure) and remembers only
///                  its SHA-256 hash, so the real code is never stored.
///                  A new code replaces the old one.
///  2. The code is emailed to the address the user typed (see EmailService).
///  3. verify()     checks what the user typed against the hash:
///                    - the code is valid for 5 minutes,
///                    - 5 wrong tries lock it (the user must ask for a new code),
///                    - a correct code can be used only once.
///  4. resend       is allowed every 30 seconds (cooldownLeft()).
///                  When a code EXPIRES, the verify screen automatically
///                  generates a new one and emails it (needsRenewal()).
///  5. consumeVerified() is called by AuthService.register(). The account is
///                  created ONLY if this email passed step 3 in the last 10 minutes.
class OtpService {
  static const int length = 6;
  static const Duration validity = Duration(minutes: 5);
  static const int maxAttempts = 5;
  static const Duration resendCooldown = Duration(seconds: 30);
  static const Duration verifiedWindow = Duration(minutes: 10);

  static final Random _rng = Random.secure();
  static final Map<String, _OtpEntry> _entries = {};

  static String _key(String email) => email.trim().toLowerCase();

  static String _hash(String email, String code) =>
      sha256.convert(utf8.encode('otp::${_key(email)}::$code')).toString();

  /// Step 1: create a fresh 6-digit code (100000 - 999999) and return it.
  static String generate(String email) {
    final code = (100000 + _rng.nextInt(900000)).toString();
    final now = DateTime.now();
    _entries[_key(email)] =
        _OtpEntry(_hash(email, code), now, now.add(validity));
    return code;
  }

  /// Seconds the user must still wait before asking for another code.
  static Duration cooldownLeft(String email) {
    final e = _entries[_key(email)];
    if (e == null) return Duration.zero;
    final left = resendCooldown - DateTime.now().difference(e.issuedAt);
    return left.isNegative ? Duration.zero : left;
  }

  /// Time left before the current code expires (zero if expired or none).
  static Duration expiresIn(String email) {
    final e = _entries[_key(email)];
    if (e == null) return Duration.zero;
    final left = e.expires.difference(DateTime.now());
    return left.isNegative ? Duration.zero : left;
  }

  /// True when the code has expired (or is gone) and was not already used
  /// successfully, so a fresh code must be generated and emailed.
  static bool needsRenewal(String email) {
    final e = _entries[_key(email)];
    if (e == null) return true;
    if (e.verifiedUntil != null) return false;
    return DateTime.now().isAfter(e.expires);
  }

  /// Step 3: check the code the user typed.
  static OtpResult verify(String email, String input) {
    final key = _key(email);
    final e = _entries[key];
    if (e == null) {
      return const OtpResult(false, 'No code was requested. Tap Resend code.');
    }
    final now = DateTime.now();
    if (now.isAfter(e.expires)) {
      // Keep the entry: the screen sees needsRenewal() and sends a new code.
      return const OtpResult(false, 'This code has expired.');
    }
    if (e.attempts >= maxAttempts) {
      return const OtpResult(
          false, 'Too many wrong tries. Tap Resend code to get a new one.');
    }
    final code = input.trim();
    if (code.length != length || e.hash != _hash(email, code)) {
      e.attempts++;
      final left = maxAttempts - e.attempts;
      return OtpResult(
          false,
          left <= 0
              ? 'Too many wrong tries. Tap Resend code to get a new one.'
              : 'Incorrect code. $left ${left == 1 ? 'try' : 'tries'} left.');
    }
    e.hash = ''; // a code can be used only once
    e.verifiedUntil = now.add(verifiedWindow);
    return const OtpResult(true, 'Verified');
  }

  /// Step 5: true once (and only once) if this email was verified recently.
  static bool consumeVerified(String email) {
    final key = _key(email);
    final e = _entries[key];
    final until = e?.verifiedUntil;
    if (e == null || until == null || DateTime.now().isAfter(until)) {
      return false;
    }
    _entries.remove(key);
    return true;
  }
}
