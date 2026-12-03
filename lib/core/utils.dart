import 'package:intl/intl.dart';
import '../models/models.dart';

String formatTime(int ms) =>
    DateFormat('h:mm a').format(DateTime.fromMillisecondsSinceEpoch(ms));

bool sameDay(int a, int b) {
  final x = DateTime.fromMillisecondsSinceEpoch(a);
  final y = DateTime.fromMillisecondsSinceEpoch(b);
  return x.year == y.year && x.month == y.month && x.day == y.day;
}

int _daysAgo(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day)
      .difference(DateTime(d.year, d.month, d.day))
      .inDays;
}

String listTime(int ms) {
  if (ms == 0) return '';
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  final diff = _daysAgo(ms);
  if (diff <= 0) return DateFormat('h:mm a').format(d);
  if (diff == 1) return 'Yesterday';
  if (diff < 7) return DateFormat('EEE').format(d);
  return DateFormat('MMM d').format(d);
}

String dayLabel(int ms) {
  final diff = _daysAgo(ms);
  if (diff <= 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  return DateFormat('EEEE, MMM d').format(DateTime.fromMillisecondsSinceEpoch(ms));
}

String formatDuration(int secs) =>
    '${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}';

String presenceText(AppUser u) {
  if (u.showOnline && u.online) return 'Online';
  if (u.showLastSeen && u.lastSeen > 0) {
    return 'Last seen ${listTime(u.lastSeen)}';
  }
  return 'Offline';
}

String messagePreview(Message m) {
  switch (m.type) {
    case 'image':
      return '📷 Photo';
    case 'file':
      return '📎 ${m.fileName}';
    case 'voice':
      return '🎤 Voice message';
    case 'sticker':
      return '🙂 Sticker';
    default:
      return m.text;
  }
}
