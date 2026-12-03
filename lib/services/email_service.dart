import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/config.dart';

class EmailException implements Exception {
  final String message;
  EmailException(this.message);
  @override
  String toString() => message;
}

/// Sends real emails with EmailJS (no server needed).
///
/// EmailJS template: To = {{to_email}}, Subject = {{subject}}, Body = {{message}}.
/// Codes are emailed straight to the user. If the EMAILJS_* values are missing
/// or wrong, see [AppConfig.showCodeIfEmailFails].
class EmailService {
  static bool get configured =>
      AppConfig.emailJsServiceId.isNotEmpty &&
      AppConfig.emailJsTemplateId.isNotEmpty &&
      AppConfig.emailJsPublicKey.isNotEmpty;

  /// Non-null when a value is missing or still a placeholder from the README.
  static String? get configProblem {
    final values = {
      'EMAILJS_SERVICE_ID': AppConfig.emailJsServiceId,
      'EMAILJS_TEMPLATE_ID': AppConfig.emailJsTemplateId,
      'EMAILJS_PUBLIC_KEY': AppConfig.emailJsPublicKey,
    };
    for (final e in values.entries) {
      final v = e.value.trim();
      if (v.isEmpty) return '${e.key} is missing.';
      if (v.contains('xxx') || v.contains('PASTE_HERE') || v == 'ang_public_key_mo' || v == 'your_public_key') {
        return '${e.key} still has the example text. Use the real value from EmailJS.';
      }
    }
    if (!AppConfig.emailJsServiceId.startsWith('service_')) {
      return 'EMAILJS_SERVICE_ID should start with "service_".';
    }
    if (!AppConfig.emailJsTemplateId.startsWith('template_')) {
      return 'EMAILJS_TEMPLATE_ID should start with "template_".';
    }
    return null;
  }

  static String _explain(int status, String body) {
    final detail = body.trim().isEmpty
        ? ''
        : ' EmailJS says: ${body.trim().length > 160 ? body.trim().substring(0, 160) : body.trim()}';
    switch (status) {
      case 400:
      case 404:
        return 'EmailJS could not find your account, service or template '
            '($status). Re-check the Service ID, Template ID and Public Key.$detail';
      case 403:
        return 'EmailJS blocked the request (403). In EmailJS > Account > '
            'Security, allow API calls from non-browser apps.$detail';
      case 412:
        return 'Your email service (e.g. Gmail) needs to be reconnected in EmailJS.$detail';
      case 429:
        return 'Too many emails were sent. Please wait a little and try again.';
      default:
        return 'The email could not be sent ($status).$detail';
    }
  }

  /// Why the last email was not sent (null when it was sent).
  static String? lastProblem;

  static bool _fail(String reason) {
    lastProblem = reason;
    if (AppConfig.showCodeIfEmailFails) return false;
    throw EmailException(reason);
  }

  /// Returns true when the email was sent. When it could not be sent it returns
  /// false (demo fallback) or throws [EmailException], see
  /// [AppConfig.showCodeIfEmailFails]. [lastProblem] holds the reason.
  static Future<bool> send({
    required String toEmail,
    required String toName,
    required String subject,
    required String message,
  }) async {
    lastProblem = null;
    final problem = configProblem;
    if (problem != null) return _fail(problem);
    http.Response res;
    try {
      res = await http
          .post(
            Uri.parse('https://api.emailjs.com/api/v1.0/email/send'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'service_id': AppConfig.emailJsServiceId,
              'template_id': AppConfig.emailJsTemplateId,
              'user_id': AppConfig.emailJsPublicKey,
              'template_params': {
                'to_email': toEmail,
                'to_name': toName,
                'subject': subject,
                'message': message,
              },
            }),
          )
          .timeout(const Duration(seconds: 20));
    } catch (_) {
      return _fail(
          'Could not reach the email service. Check your internet connection.');
    }
    if (res.statusCode != 200) return _fail(_explain(res.statusCode, res.body));
    return true;
  }

  /// 6-digit code email. [reset] = true for Forgot password.
  static Future<bool> sendOtp({
    required String toEmail,
    required String toName,
    required String code,
    bool reset = false,
  }) =>
      send(
        toEmail: toEmail,
        toName: toName,
        subject: reset
            ? 'Your J&J Messenger password reset code'
            : 'Your J&J Messenger verification code',
        message: 'Hi $toName,\n\n'
            '${reset ? 'Your password reset code is' : 'Your J&J Messenger verification code is'}: $code\n\n'
            'It expires in 5 minutes and works only once. If you did not '
            '${reset ? 'ask to reset your password' : 'try to create an account'}, '
            'you can ignore this email.\n\n- J&J Messenger',
      );
}
