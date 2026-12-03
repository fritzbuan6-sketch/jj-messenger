import '../models/models.dart';

/// Turns a user into the text stored inside their QR code, and back.
/// Format: jjmessenger://add?uid=...&name=...&email=...
class QrCodec {
  static String encode(AppUser u) => Uri(
        scheme: 'jjmessenger',
        host: 'add',
        queryParameters: {'uid': u.uid, 'name': u.name, 'email': u.email},
      ).toString();

  static AppUser? decode(String raw) {
    final uri = Uri.tryParse(raw.trim());
    if (uri == null || uri.scheme != 'jjmessenger' || uri.host != 'add') {
      return null;
    }
    final uid = uri.queryParameters['uid'];
    final name = uri.queryParameters['name'];
    if (uid == null || uid.isEmpty || name == null || name.isEmpty) return null;
    return AppUser(
      uid: uid,
      name: name,
      email: uri.queryParameters['email'] ?? '',
    );
  }
}
