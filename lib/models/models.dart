class AppUser {
  final String uid;
  final String name;
  final String email;
  final String photoUrl;
  final String bio;
  final String username;
  final String phone;
  final String birthday; // yyyy-MM-dd
  final String gender;
  final String city;
  final String province;
  final bool online;
  final int lastSeen;
  final bool showOnline;
  final bool showLastSeen;
  final bool readReceipts;
  final bool notificationsEnabled;

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    this.photoUrl = '',
    this.bio = '',
    this.username = '',
    this.phone = '',
    this.birthday = '',
    this.gender = '',
    this.city = '',
    this.province = '',
    this.online = false,
    this.lastSeen = 0,
    this.showOnline = true,
    this.showLastSeen = true,
    this.readReceipts = true,
    this.notificationsEnabled = true,
  });

  factory AppUser.fromMap(Map<String, dynamic> m) => AppUser(
        uid: m['uid'] as String? ?? '',
        name: m['name'] as String? ?? 'Unknown',
        email: m['email'] as String? ?? '',
        photoUrl: m['photoUrl'] as String? ?? '',
        bio: m['bio'] as String? ?? '',
        username: m['username'] as String? ?? '',
        phone: m['phone'] as String? ?? '',
        birthday: m['birthday'] as String? ?? '',
        gender: m['gender'] as String? ?? '',
        city: m['city'] as String? ?? '',
        province: m['province'] as String? ?? '',
        online: m['online'] == true,
        lastSeen: (m['lastSeen'] as num?)?.toInt() ?? 0,
        showOnline: m['showOnline'] != false,
        showLastSeen: m['showLastSeen'] != false,
        readReceipts: m['readReceipts'] != false,
        notificationsEnabled: m['notificationsEnabled'] != false,
      );

  Map<String, Object?> toMap() => {
        'uid': uid,
        'name': name,
        'email': email,
        'photoUrl': photoUrl,
        'bio': bio,
        'username': username,
        'phone': phone,
        'birthday': birthday,
        'gender': gender,
        'city': city,
        'province': province,
        'online': online,
        'lastSeen': lastSeen,
        'showOnline': showOnline,
        'showLastSeen': showLastSeen,
        'readReceipts': readReceipts,
        'notificationsEnabled': notificationsEnabled,
      };
}

class Message {
  final String id;
  final String senderId;
  final String senderName;
  final String type; // text, image, file, voice, sticker
  final String text;
  final String url;
  final String fileName;
  final int duration;
  final int time;
  final bool read;

  const Message({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.type,
    required this.text,
    required this.url,
    required this.fileName,
    required this.duration,
    required this.time,
    required this.read,
  });

  Message withRead() => Message(
        id: id,
        senderId: senderId,
        senderName: senderName,
        type: type,
        text: text,
        url: url,
        fileName: fileName,
        duration: duration,
        time: time,
        read: true,
      );

  factory Message.fromMap(String id, Map<String, dynamic> m) => Message(
        id: id,
        senderId: m['senderId'] as String? ?? '',
        senderName: m['senderName'] as String? ?? '',
        type: m['type'] as String? ?? 'text',
        text: m['text'] as String? ?? '',
        url: m['url'] as String? ?? '',
        fileName: m['fileName'] as String? ?? '',
        duration: (m['duration'] as num?)?.toInt() ?? 0,
        time: (m['time'] as num?)?.toInt() ?? 0,
        read: m['read'] == true,
      );
}

class ChatSummary {
  final String chatId;
  final bool isGroup;
  final String? peerId;
  final String groupName;
  final String lastMessage;
  final int lastTime;
  final int unread;
  final bool pinned;
  final bool muted;
  final bool trashed; // moved to Archive by Delete

  const ChatSummary({
    required this.chatId,
    required this.isGroup,
    this.peerId,
    this.groupName = '',
    this.lastMessage = '',
    this.lastTime = 0,
    this.unread = 0,
    this.pinned = false,
    this.muted = false,
    this.trashed = false,
  });

  factory ChatSummary.fromMap(String id, Map<String, dynamic> m) => ChatSummary(
        chatId: id,
        isGroup: m['isGroup'] == true,
        peerId: m['peerId'] as String?,
        groupName: m['groupName'] as String? ?? '',
        lastMessage: m['lastMessage'] as String? ?? '',
        lastTime: (m['lastTime'] as num?)?.toInt() ?? 0,
        unread: (m['unread'] as num?)?.toInt() ?? 0,
      );
}

class ChatTarget {
  final String chatId;
  final bool isGroup;
  final List<String> members;
  final String? peerId;
  final String groupName;
  const ChatTarget({
    required this.chatId,
    required this.isGroup,
    required this.members,
    this.peerId,
    this.groupName = '',
  });
}

class CallInvite {
  final String callerId;
  final String callerName;
  final String callerPhoto;
  final String channel;
  final bool video;
  final String status; // ringing, accepted, declined
  final int time;

  const CallInvite({
    required this.callerId,
    required this.callerName,
    required this.callerPhoto,
    required this.channel,
    required this.video,
    required this.status,
    required this.time,
  });

  factory CallInvite.fromMap(Map<String, dynamic> m) => CallInvite(
        callerId: m['callerId'] as String? ?? '',
        callerName: m['callerName'] as String? ?? 'Unknown',
        callerPhoto: m['callerPhoto'] as String? ?? '',
        channel: m['channel'] as String? ?? '',
        video: m['video'] == true,
        status: m['status'] as String? ?? 'ringing',
        time: (m['time'] as num?)?.toInt() ?? 0,
      );
}

class CallLog {
  final String id;
  final String peerId;
  final bool outgoing;
  final bool video;
  final int time;
  final String status; // answered, missed, declined
  final int duration;

  const CallLog({
    required this.id,
    required this.peerId,
    required this.outgoing,
    required this.video,
    required this.time,
    required this.status,
    required this.duration,
  });

  factory CallLog.fromMap(String id, Map<String, dynamic> m) => CallLog(
        id: id,
        peerId: m['peerId'] as String? ?? '',
        outgoing: m['outgoing'] == true,
        video: m['video'] == true,
        time: (m['time'] as num?)?.toInt() ?? 0,
        status: m['status'] as String? ?? 'answered',
        duration: (m['duration'] as num?)?.toInt() ?? 0,
      );
}

/// A word (or phrase) that plays an emoji animation when it is sent in a chat.
class WordEffect {
  final String word;
  final String emoji;
  const WordEffect(this.word, this.emoji);
}

/// Per-conversation settings (quick reaction, word effects, mute, auto-save).
class ChatPrefs {
  final String quickReaction;
  final bool autoSave;
  final bool muted;
  final List<WordEffect> effects;

  const ChatPrefs({
    this.quickReaction = '👍',
    this.autoSave = false,
    this.muted = false,
    this.effects = const [],
  });

  ChatPrefs copyWith({
    String? quickReaction,
    bool? autoSave,
    bool? muted,
    List<WordEffect>? effects,
  }) =>
      ChatPrefs(
        quickReaction: quickReaction ?? this.quickReaction,
        autoSave: autoSave ?? this.autoSave,
        muted: muted ?? this.muted,
        effects: effects ?? this.effects,
      );
}
