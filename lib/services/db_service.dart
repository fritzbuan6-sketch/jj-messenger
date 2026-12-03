import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../core/config.dart';
import '../models/models.dart';

class AuthException implements Exception {
  final String message;
  AuthException(this.message);
  @override
  String toString() => message;
}

/// A conversation (one-to-one or group), as stored in Realtime Database.
class _Chat {
  final String id;
  bool isGroup;
  String groupName;
  List<String> members;
  String lastMessage;
  int lastTime;

  _Chat({
    required this.id,
    required this.isGroup,
    this.groupName = '',
    required this.members,
    this.lastMessage = '',
    this.lastTime = 0,
  });
}

/// The ONLY data layer of the app. It is backed by Firebase now:
///
///   * Firebase Authentication  -> sign up / log in / change password
///   * Realtime Database        -> users, chats, messages, contacts, call logs
///   * Cloud Storage            -> photos, voice messages and files
///
/// Screens never talk to Firebase directly. This class keeps a live copy
/// (cache) of the data in memory: Firebase listeners fill the cache and call
/// [_notify], and every stream below is derived from the cache. That is why the
/// screens did not have to change when the app moved from demo data to Firebase.
///
/// Database layout (see database.rules.json):
///   users/{uid}                    profile (name, username, photoUrl, online, ...)
///   usernames/{username} = uid     makes usernames unique
///   emailIndex/{email}   = uid     lets the app check "email already registered"
///   fcmTokens/{uid}      = token   push notification token (write-only for clients)
///   contacts/{uid}/{contactUid} = true
///   chats/{chatId}                 isGroup, groupName, lastMessage, lastTime,
///                                  members/{uid}, pinned/{msgId}, reactions/{msgId}
///   messages/{chatId}/{msgId}      senderId, senderName, type, text, url, ...
///   userChats/{uid}/{chatId}       MY settings for that chat: unread, pinned,
///                                  archived, trashed, archivedAt, clearedAt,
///                                  theme, prefs, nicks/{uid}
///   callLogs/{uid}/{id}            call history
class Db {
  // ---- Live copy of the data (filled by Firebase listeners) ----
  static final Map<String, AppUser> _users = {};
  static final Map<String, _Chat> _chats = {};
  static final Map<String, List<Message>> _msgs = {};
  static final Set<String> _contacts = {};
  static final List<CallLog> _logs = [];
  static final Map<String, Uint8List> _blobs = {};
  static final Set<String> _fetching = {};
  static final Map<String, Set<String>> _pinned = {};
  static final Map<String, Map<String, String>> _reactions = {};

  // ---- My own per-chat settings (userChats/{me}/{chatId}) ----
  static final Map<String, int> _unread = {};
  static final Map<String, String> _chatThemes = {};
  static final Map<String, ChatPrefs> _prefs = {};
  static final Set<String> _pinnedChats = {};
  static final Map<String, bool> _archived = {}; // chatId -> true if moved by Delete
  static final Map<String, int> _cleared = {}; // chatId -> time this person deleted the chat
  static final Map<String, int> _archivedAt = {}; // chatId -> time it was archived
  static final Map<String, Map<String, String>> _nicknames = {}; // chatId -> uid -> nickname

  static final StreamController<void> _changes =
      StreamController<void>.broadcast();
  static final List<StreamSubscription<dynamic>> _subs = [];
  static final Map<String, List<StreamSubscription<dynamic>>> _chatSubs = {};

  static String? _meId;
  static bool _ready = false;

  /// Chat currently open on screen (no banner is shown for it).
  static String? activeChatId;

  static String get me => _meId ?? '';

  static String directId(String a, String b) =>
      a.compareTo(b) < 0 ? '${a}_$b' : '${b}_$a';

  static void _notify() => _changes.add(null);

  // ---------------- Firebase helpers ----------------
  static FirebaseDatabase get _db => AppConfig.databaseUrl.isEmpty
      ? FirebaseDatabase.instance
      : FirebaseDatabase.instanceFor(
          app: Firebase.app(), databaseURL: AppConfig.databaseUrl);

  static DatabaseReference _r([String? path]) => _db.ref(path);

  /// A reference into the Realtime Database (used by the call code).
  static DatabaseReference ref([String? path]) => _r(path);

  /// Settings of the signed-in person for one chat.
  static DatabaseReference _uc(String chatId) => _r('userChats/$me/$chatId');

  static Map<String, dynamic> _map(Object? v) {
    if (v is Map) return v.map((k, val) => MapEntry(k.toString(), val));
    return <String, dynamic>{};
  }

  static int _int(Object? v) => (v as num?)?.toInt() ?? 0;

  /// Firebase keys cannot contain . $ # [ ] / so usernames and emails are
  /// encoded before they are used as a key.
  static String _key(String s) =>
      Uri.encodeComponent(s.trim().toLowerCase()).replaceAll('.', '%2E');

  static int _now() => DateTime.now().millisecondsSinceEpoch;

  /// A live view of the data. Every listener gets its own copy (current value
  /// first, then a new value after each change), so a screen can listen again
  /// after it was rebuilt: no more "Stream has already been listened to".
  static Stream<T> _derive<T>(T Function() compute) => Stream<T>.multi((c) {
        c.add(compute());
        final sub = _changes.stream.listen((_) => c.add(compute()));
        c.onCancel = sub.cancel;
      });

  // ---------------- Setup & auth ----------------
  static void init() {
    if (_ready) return;
    _ready = true;
  }

  static String _authMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'invalid-login-credentials':
        return 'Incorrect email or password.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'No internet connection. Please check your network.';
      case 'email-already-in-use':
        return 'This email is already registered.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'requires-recent-login':
        return 'Please log in again and retry.';
      case 'operation-not-allowed':
        return 'Email/Password sign-in is not enabled in the Firebase console.';
      default:
        return e.message ?? 'Something went wrong (${e.code}).';
    }
  }

  static Future<void> signIn(String email, String password) async {
    init();
    try {
      final cred = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email.trim(), password: password);
      await _startSession(cred.user!.uid);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_authMessage(e));
    }
  }

  /// True when another account already uses this username.
  static Future<bool> usernameTaken(String username, {String? exceptUid}) async {
    final n = username.trim().toLowerCase().replaceAll('@', '');
    if (n.isEmpty) return false;
    try {
      final s = await _r('usernames/${_key(n)}').get();
      if (!s.exists) return false;
      return s.value != exceptUid;
    } catch (_) {
      return false;
    }
  }

  /// True when an account already uses this email.
  static Future<bool> emailExists(String email) async {
    try {
      final s = await _r('emailIndex/${_key(email)}').get();
      return s.exists;
    } catch (_) {
      return false;
    }
  }

  /// Reserves a username for [uid]. False when somebody else has it.
  static Future<bool> _claimUsername(String un, String uid) async {
    final res = await _r('usernames/${_key(un)}').runTransaction((cur) =>
        (cur == null || cur == uid)
            ? Transaction.success(uid)
            : Transaction.abort());
    return res.committed;
  }

  static Future<void> signUp(String name, String email, String password,
      {Map<String, String> profile = const {}}) async {
    init();
    final e = email.trim().toLowerCase();
    final un = (profile['username'] ?? '').trim().toLowerCase().replaceAll('@', '');
    late final User user;
    try {
      final cred = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: e, password: password);
      user = cred.user!;
    } on FirebaseAuthException catch (ex) {
      throw AuthException(_authMessage(ex));
    }
    final uid = user.uid;
    try {
      if (un.isNotEmpty && !await _claimUsername(un, uid)) {
        throw AuthException('This username is already taken.');
      }
      final u = AppUser(
        uid: uid,
        name: name.trim(),
        email: e,
        username: un,
        phone: profile['phone'] ?? '',
        birthday: profile['birthday'] ?? '',
        gender: profile['gender'] ?? '',
        city: profile['city'] ?? '',
        province: profile['province'] ?? '',
      );
      await _r().update(<String, Object?>{
        'users/$uid': u.toMap(),
        'emailIndex/${_key(e)}': uid,
      });
      try {
        await user.updateDisplayName(name.trim());
      } catch (_) {}
    } catch (ex) {
      // Do not leave a half-created account behind.
      try {
        await user.delete();
      } catch (_) {}
      if (ex is AuthException) rethrow;
      if (ex is FirebaseException) {
        throw AuthException(
            'Could not save your profile (${ex.code}). Check that the database rules were deployed.');
      }
      throw AuthException('Could not create the account. Please try again.');
    }
    await _startSession(uid);
  }

  /// Logs out. Listeners are stopped first, then Firebase Auth signs out.
  static Future<void> signOut() async {
    final uid = _meId;
    if (uid != null) {
      try {
        await _r('users/$uid')
            .update({'online': false, 'lastSeen': _now()}).timeout(
                const Duration(seconds: 3));
      } catch (_) {}
    }
    _cancelListeners();
    _meId = null;
    activeChatId = null;
    _clearAll();
    _notify();
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
  }

  static Stream<bool> authStream() => _derive(() => _meId != null);

  /// Brings the person back in when Firebase still has their session
  /// (Firebase keeps people signed in until they log out). Call once at startup.
  static Future<void> restoreSession() async {
    init();
    try {
      final user = await FirebaseAuth.instance
          .authStateChanges()
          .first
          .timeout(const Duration(seconds: 6),
              onTimeout: () => FirebaseAuth.instance.currentUser);
      if (user != null) {
        // Not awaited: the app opens at once, data arrives a moment later.
        unawaited(_startSession(user.uid));
      }
    } catch (_) {}
  }

  /// Old demo hooks, kept so main.dart did not need to change. Firebase keeps
  /// the accounts and the chats now, so there is nothing to load here.
  static Future<void> loadAccounts() async {
    init();
  }

  static Future<void> loadChats() async {
    init();
  }

  static Future<void> _startSession(String uid) async {
    _cancelListeners();
    _clearAll();
    _meId = uid;
    _notify(); // the UI can already show the app
    await _ensureProfile(uid);
    if (_meId != uid) return; // logged out while loading
    _listen(uid);
    _presence(uid);
    _notify();
  }

  /// Makes sure users/{uid} exists (for example an account created by hand in
  /// the Firebase console) and puts it in the cache.
  static Future<void> _ensureProfile(String uid) async {
    try {
      final s = await _r('users/$uid').get();
      if (s.exists) {
        _users[uid] = AppUser.fromMap({..._map(s.value), 'uid': uid});
      } else {
        final fu = FirebaseAuth.instance.currentUser;
        final email = (fu?.email ?? '').toLowerCase();
        final dn = fu?.displayName ?? '';
        final u = AppUser(
          uid: uid,
          name: dn.isNotEmpty
              ? dn
              : (email.isEmpty ? 'User' : email.split('@').first),
          email: email,
        );
        await _r('users/$uid').set(u.toMap());
        _users[uid] = u;
        if (email.isNotEmpty) {
          try {
            await _r('emailIndex/${_key(email)}').set(uid);
          } catch (_) {}
        }
      }
      _notify();
    } catch (_) {}
  }

  static void _presence(String uid) {
    try {
      final ref = _r('users/$uid');
      unawaited(ref
          .onDisconnect()
          .update({'online': false, 'lastSeen': ServerValue.timestamp}));
      unawaited(ref.update({'online': true}));
    } catch (_) {}
  }

  static void _clearAll() {
    _users.clear();
    _chats.clear();
    _msgs.clear();
    _contacts.clear();
    _logs.clear();
    _pinned.clear();
    _reactions.clear();
    _unread.clear();
    _chatThemes.clear();
    _prefs.clear();
    _pinnedChats.clear();
    _archived.clear();
    _cleared.clear();
    _archivedAt.clear();
    _nicknames.clear();
  }

  // ---------------- Firebase listeners ----------------
  static void _cancelListeners() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    for (final list in _chatSubs.values) {
      for (final s in list) {
        s.cancel();
      }
    }
    _chatSubs.clear();
  }

  static void _listen(String uid) {
    // Everybody (for search, contacts and profile pictures).
    _subs.add(_r('users').onValue.listen((e) {
      _users.clear();
      _map(e.snapshot.value).forEach((k, v) {
        final u = AppUser.fromMap({..._map(v), 'uid': k});
        _users[k] = u;
        _prefetch(u.photoUrl);
      });
      _notify();
    }, onError: (_) {}));

    _subs.add(_r('contacts/$uid').onValue.listen((e) {
      _contacts
        ..clear()
        ..addAll(_map(e.snapshot.value).keys);
      _notify();
    }, onError: (_) {}));

    _subs.add(_r('callLogs/$uid').onValue.listen((e) {
      _logs
        ..clear()
        ..addAll([
          for (final en in _map(e.snapshot.value).entries)
            CallLog.fromMap(en.key, _map(en.value))
        ]);
      _logs.sort((a, b) => b.time.compareTo(a.time));
      _notify();
    }, onError: (_) {}));

    _subs.add(_r('userChats/$uid').onValue.listen(_onUserChats,
        onError: (_) {}));
  }

  static ChatPrefs _prefsFrom(Map<String, dynamic> m) {
    final raw = m['e'];
    final list = raw is List
        ? raw
        : (raw is Map ? raw.values.toList() : const <Object?>[]);
    return ChatPrefs(
      quickReaction: (m['q'] as String?) ?? '👍',
      autoSave: m['a'] == true,
      muted: m['m'] == true,
      effects: [
        for (final w in list)
          if (w is Map) WordEffect('${w['w'] ?? ''}', '${w['e'] ?? ''}')
      ],
    );
  }

  static Map<String, Object?> _prefsTo(ChatPrefs p) => {
        'q': p.quickReaction,
        'a': p.autoSave,
        'm': p.muted,
        'e': [
          for (final w in p.effects) {'w': w.word, 'e': w.emoji}
        ],
      };

  /// My own settings per chat changed (unread, pins, archive, themes ...).
  static void _onUserChats(DatabaseEvent e) {
    final m = _map(e.snapshot.value);
    _unread.clear();
    _chatThemes.clear();
    _prefs.clear();
    _pinnedChats.clear();
    _archived.clear();
    _archivedAt.clear();
    _cleared.clear();
    _nicknames.clear();
    m.forEach((chatId, raw) {
      final v = _map(raw);
      _unread[chatId] = _int(v['unread']);
      if (v['pinned'] == true) _pinnedChats.add(chatId);
      if (v['archived'] == true) {
        _archived[chatId] = v['trashed'] == true;
        _archivedAt[chatId] = _int(v['archivedAt']);
      }
      final cl = _int(v['clearedAt']);
      if (cl > 0) _cleared[chatId] = cl;
      final th = v['theme'] as String?;
      if (th != null && th.isNotEmpty) _chatThemes[chatId] = th;
      if (v['prefs'] != null) _prefs[chatId] = _prefsFrom(_map(v['prefs']));
      final nk = _map(v['nicks']);
      if (nk.isNotEmpty) {
        _nicknames[chatId] = {for (final n in nk.entries) n.key: '${n.value}'};
      }
    });
    _syncChatListeners(m.keys.toSet());
    _notify();
  }

  /// One listener pair (chat info + messages) for every chat I belong to.
  static void _syncChatListeners(Set<String> ids) {
    for (final id in ids) {
      if (!_chatSubs.containsKey(id)) _attachChat(id);
    }
    for (final id in _chatSubs.keys.toList()) {
      if (!ids.contains(id)) _detachChat(id);
    }
  }

  static void _attachChat(String id) {
    final info = _r('chats/$id').onValue.listen((e) {
      if (e.snapshot.value == null) {
        _chats.remove(id);
        _notify();
        return;
      }
      final m = _map(e.snapshot.value);
      _chats[id] = _Chat(
        id: id,
        isGroup: m['isGroup'] == true,
        groupName: (m['groupName'] as String?) ?? '',
        members: _map(m['members']).keys.toList(),
        lastMessage: (m['lastMessage'] as String?) ?? '',
        lastTime: _int(m['lastTime']),
      );
      _pinned[id] = _map(m['pinned']).keys.toSet();
      _reactions[id] = {
        for (final r in _map(m['reactions']).entries) r.key: '${r.value}'
      };
      _notify();
    }, onError: (_) {});

    final msgs = _r('messages/$id').limitToLast(300).onValue.listen((e) {
      final list = <Message>[];
      _map(e.snapshot.value).forEach((k, v) {
        final msg = Message.fromMap(k, _map(v));
        list.add(msg);
        if (msg.type == 'image' || msg.type == 'voice' || msg.type == 'file') {
          _prefetch(msg.url);
        }
      });
      list.sort((a, b) => a.time.compareTo(b.time));
      _msgs[id] = list;
      _notify();
    }, onError: (_) {});

    _chatSubs[id] = [info, msgs];
  }

  static void _detachChat(String id) {
    for (final s in _chatSubs.remove(id) ?? const <StreamSubscription<dynamic>>[]) {
      s.cancel();
    }
    _chats.remove(id);
    _msgs.remove(id);
    _pinned.remove(id);
    _reactions.remove(id);
  }

  // ---------------- Users ----------------
  static Stream<AppUser?> userStream(String uid) => _derive(() => _users[uid]);

  static AppUser? userNow(String uid) => _users[uid];

  static Future<AppUser?> getUser(String uid) async {
    final cached = _users[uid];
    if (cached != null) return cached;
    try {
      final s = await _r('users/$uid').get();
      if (s.exists) {
        final u = AppUser.fromMap({..._map(s.value), 'uid': uid});
        _users[uid] = u;
        _notify();
        return u;
      }
    } catch (_) {}
    return null;
  }

  static Stream<List<AppUser>> allUsers() => _derive(() {
        final list = _users.values.where((u) => u.uid != me).toList();
        list.sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        return list;
      });

  static Future<void> updateUser(Map<String, Object?> data) async {
    final uid = me;
    if (uid.isEmpty) return;
    final d = Map<String, Object?>.of(data);
    if (d.containsKey('username')) {
      final newUn =
          ((d['username'] as String?) ?? '').trim().toLowerCase().replaceAll('@', '');
      final oldUn = _users[uid]?.username ?? '';
      d['username'] = newUn;
      if (newUn != oldUn) {
        if (newUn.isNotEmpty && !await _claimUsername(newUn, uid)) {
          throw AuthException('This username is already taken.');
        }
        if (oldUn.isNotEmpty) {
          try {
            await _r('usernames/${_key(oldUn)}').remove();
          } catch (_) {}
        }
      }
    }
    d.remove('uid');
    d.remove('email');
    await _r('users/$uid').update(d);
  }

  static Future<void> setOnline(bool online) async {
    if (me.isEmpty) return;
    try {
      await _r('users/$me').update({
        'online': online,
        if (!online) 'lastSeen': _now(),
      });
    } catch (_) {}
  }

  /// Saves this phone's push notification token (see push_service.dart).
  static Future<void> saveFcmToken(String token) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await _r('fcmTokens/$uid').set(token);
    } catch (_) {}
  }

  // ---------------- Password tools ----------------
  /// Firebase emails a reset link (the account owner chooses the new password
  /// on that page).
  static Future<void> sendPasswordReset(String email) async {
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        throw AuthException('No account was found with this email.');
      }
      throw AuthException(_authMessage(e));
    }
  }

  static Future<void> changePassword(String current, String next) async {
    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email;
    if (user == null || email == null) {
      throw AuthException('You are not signed in.');
    }
    try {
      await user.reauthenticateWithCredential(
          EmailAuthProvider.credential(email: email, password: current));
      await user.updatePassword(next);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        throw AuthException('Your current password is incorrect.');
      }
      throw AuthException(_authMessage(e));
    }
  }

  /// Adds a user found through a QR code (if not already known) and returns it.
  /// The real profile arrives from the database a moment later.
  static AppUser importUser(AppUser u) {
    final existing = _users[u.uid];
    if (existing != null) return existing;
    final added = AppUser(
      uid: u.uid,
      name: u.name,
      email: u.email,
      bio: 'Added via QR code',
    );
    _users[u.uid] = added;
    _notify();
    return added;
  }

  // ---------------- Files (Cloud Storage) ----------------
  static String _safePath(String p) => p
      .split('/')
      .map((s) => s.replaceAll(RegExp(r'[#\[\]*?]'), '_'))
      .join('/');

  /// Biggest file that is kept inside the Realtime Database (no Storage).
  static const int _maxInlineBytes = 700 * 1024;

  /// Saves a picture / voice message / file and returns its url.
  ///  * AppConfig.useStorage = true  -> Cloud Storage (download url, up to 25 MB)
  ///  * AppConfig.useStorage = false -> Realtime Database (url "rtdb:<id>", up to
  ///    about 700 KB), so everything works without enabling Storage.
  /// The bytes are also kept in memory so the picture shows at once.
  static Future<String> upload(String path, Uint8List bytes,
      {String? contentType, bool persist = true}) async {
    if (AppConfig.useStorage) {
      final ref = FirebaseStorage.instance.ref(_safePath(path));
      await ref.putData(bytes,
          contentType == null ? null : SettableMetadata(contentType: contentType));
      final url = await ref.getDownloadURL();
      _blobs[url] = bytes;
      return url;
    }
    if (bytes.length > _maxInlineBytes) {
      throw AuthException(
          'This file is too big (${(bytes.length / 1024).round()} KB). '
          'Without Firebase Storage the limit is ${_maxInlineBytes ~/ 1024} KB.');
    }
    final id = _r('blobs').push().key!;
    await _r('blobs/$id').set({
      'data': base64Encode(bytes),
      'type': contentType ?? '',
      'owner': me,
      'time': _now(),
    });
    final url = 'rtdb:$id';
    _blobs[url] = bytes;
    return url;
  }

  /// Downloads a file once and keeps it in memory. The screens read it with
  /// [bytesFor]. Works for Storage urls (https) and Database files (rtdb:).
  static void _prefetch(String url) {
    final isDb = url.startsWith('rtdb:');
    if ((!isDb && !url.startsWith('http')) ||
        _blobs.containsKey(url) ||
        !_fetching.add(url)) {
      return;
    }
    () async {
      try {
        if (isDb) {
          final s = await _r('blobs/${url.substring(5)}/data').get();
          if (s.exists) {
            _blobs[url] = base64Decode('${s.value}');
            _notify();
          }
        } else {
          final data = await FirebaseStorage.instance
              .refFromURL(url)
              .getData(25 * 1024 * 1024);
          if (data != null) {
            _blobs[url] = data;
            _notify();
          }
        }
      } catch (_) {}
    }();
  }

  static Uint8List? bytesFor(String url) => _blobs[url];

  static Future<void> setProfilePhoto(Uint8List bytes) async {
    final url = await upload('profiles/$me/${_now()}.jpg', bytes,
        contentType: 'image/jpeg');
    await updateUser({'photoUrl': url});
  }

  // ---------------- Contacts ----------------
  /// People you added or have chatted with.
  static Stream<List<AppUser>> contactUsers() => _derive(() {
        final list = _contacts
            .map((id) => _users[id])
            .whereType<AppUser>()
            .where((u) => u.uid != me)
            .toList();
        list.sort((a, b) {
          final ao = a.showOnline && a.online;
          final bo = b.showOnline && b.online;
          if (ao != bo) return ao ? -1 : 1;
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        });
        return list;
      });

  static Stream<Set<String>> contactIds() =>
      _derive(() => Set<String>.of(_contacts));

  static Future<void> addContact(String uid) async {
    await _r('contacts/$me/$uid').set(true);
  }

  static Future<void> removeContact(String uid) async {
    await _r('contacts/$me/$uid').remove();
  }

  // ---------------- Chats ----------------
  static String? _peerOf(_Chat c) {
    if (c.isGroup) return null;
    for (final m in c.members) {
      if (m != me) return m;
    }
    return c.members.isEmpty ? null : c.members.first;
  }

  /// Mine to see: I am a member, and it has a message newer than the time I
  /// deleted it.
  static bool _mine(_Chat c) =>
      c.members.contains(me) && c.lastTime > (_cleared[c.id] ?? 0);

  /// Archived until a newer message arrives.
  static bool _isArchived(_Chat c) =>
      _archived.containsKey(c.id) && c.lastTime <= (_archivedAt[c.id] ?? 0);

  static ChatSummary _summary(_Chat c) => ChatSummary(
        chatId: c.id,
        isGroup: c.isGroup,
        peerId: _peerOf(c),
        groupName: c.groupName,
        lastMessage: c.lastMessage,
        lastTime: c.lastTime,
        unread: _unread[c.id] ?? 0,
        pinned: _pinnedChats.contains(c.id),
        muted: prefsNow(c.id).muted,
        trashed: _archived[c.id] ?? false,
      );

  /// Chats shown on the dashboard: pinned first, then newest. Archived chats
  /// (including chats you deleted) are not here, see [archivedSummaries].
  static Stream<List<ChatSummary>> chatSummaries() => _derive(() {
        final list = _chats.values
            .where((c) => _mine(c) && !_isArchived(c))
            .map(_summary)
            .toList();
        list.sort((a, b) {
          if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
          return b.lastTime.compareTo(a.lastTime);
        });
        return list;
      });

  static Stream<List<ChatSummary>> archivedSummaries() => _derive(() {
        final list = _chats.values
            .where((c) => _mine(c) && _isArchived(c))
            .map(_summary)
            .toList();
        list.sort((a, b) => b.lastTime.compareTo(a.lastTime));
        return list;
      });

  static Stream<int> archivedCount() => _derive(
      () => _chats.values.where((c) => _mine(c) && _isArchived(c)).length);

  static String groupNameOf(String chatId) => _chats[chatId]?.groupName ?? 'Group';

  /// Nickname set for [uid] inside this chat (null if none).
  static String? nicknameFor(String chatId, String uid) => _nicknames[chatId]?[uid];

  static Stream<Map<String, String>> nicknamesStream(String chatId) =>
      _derive(() => Map<String, String>.from(_nicknames[chatId] ?? const {}));

  /// An empty [nick] removes the nickname. The screen updates at once; if the
  /// database refuses the change, the old nickname comes back and the error
  /// is thrown so the screen can tell the person.
  static Future<void> setNickname(String chatId, String uid, String nick) async {
    final t = nick.trim();
    final before = _nicknames[chatId]?[uid];
    final map = _nicknames.putIfAbsent(chatId, () => <String, String>{});
    if (t.isEmpty) {
      map.remove(uid);
    } else {
      map[uid] = t;
    }
    _notify();
    try {
      final ref = _r('userChats/$me/$chatId/nicks/$uid');
      if (t.isEmpty) {
        await ref.remove();
      } else {
        await ref.set(t);
      }
    } catch (e) {
      if (before == null) {
        _nicknames[chatId]?.remove(uid);
      } else {
        _nicknames[chatId]?[uid] = before;
      }
      _notify();
      rethrow;
    }
  }

  static Future<void> togglePinChat(String chatId) async {
    final nowPinned = !_pinnedChats.contains(chatId);
    await _uc(chatId).update({'pinned': nowPinned ? true : null});
  }

  /// Archive hides the chat. [deleted] = true when it came from Delete: the
  /// chat waits in Archive until it is deleted there (see [deleteChat]).
  static Future<void> archiveChat(String chatId, {bool deleted = false}) async {
    if (activeChatId == chatId) activeChatId = null;
    await _uc(chatId).update({
      'archived': true,
      'trashed': deleted,
      'archivedAt': _now(),
      'pinned': null,
    });
  }

  static Future<void> restoreChat(String chatId) async {
    await _uc(chatId)
        .update({'archived': null, 'trashed': null, 'archivedAt': null});
  }

  static Future<void> markUnread(String chatId) async {
    if ((_unread[chatId] ?? 0) == 0) {
      await _uc(chatId).update({'unread': 1});
    }
  }

  static Future<void> addGroupMembers(String chatId, List<String> uids) async {
    final existing = _chats[chatId]?.members ?? const <String>[];
    final add = uids.where((u) => !existing.contains(u)).toList();
    if (add.isEmpty) return;
    final up = <String, Object?>{};
    for (final u in add) {
      up['chats/$chatId/members/$u'] = true;
      up['userChats/$u/$chatId/unread'] = 0;
    }
    await _r().update(up);
  }

  static Stream<List<Message>> messages(String chatId) => _derive(() {
        final from = _cleared[chatId] ?? 0;
        return [
          for (final m in (_msgs[chatId] ?? const <Message>[]))
            if (m.time > from) m
        ];
      });

  static String _preview(String type, String text) {
    switch (type) {
      case 'image':
        return '📷 Photo';
      case 'file':
        return '📎 File';
      case 'voice':
        return '🎤 Voice message';
      case 'sticker':
        return '🙂 Sticker';
      default:
        return text;
    }
  }

  static Future<void> sendMessage(
    ChatTarget t, {
    required String type,
    String text = '',
    String url = '',
    String fileName = '',
    int duration = 0,
  }) async {
    final peer = (t.peerId ?? '').isNotEmpty ? t.peerId! : null;
    final List<String> members;
    if (t.isGroup) {
      members = List<String>.of(_chats[t.chatId]?.members ?? t.members);
    } else {
      members = [me, if (peer != null) peer];
    }

    // A one-to-one chat is created by its first message. It must exist BEFORE
    // the message is written, because the database rules check its members.
    if (!t.isGroup) {
      await _r('chats/${t.chatId}').update(<String, Object?>{
        'isGroup': false,
        for (final m in members) 'members/$m': true,
      });
    }

    final now = _now();
    final msgId = _r('messages/${t.chatId}').push().key!;
    final up = <String, Object?>{
      'messages/${t.chatId}/$msgId': {
        'senderId': me,
        'senderName': _users[me]?.name ?? 'Me',
        'type': type,
        'text': text,
        'url': url,
        'fileName': fileName,
        'duration': duration,
        'time': now,
        'read': false,
      },
      'chats/${t.chatId}/lastMessage': _preview(type, text),
      'chats/${t.chatId}/lastTime': now,
    };
    for (final m in members) {
      // Everybody else gets +1 unread; the sender is reset to 0.
      up['userChats/$m/${t.chatId}/unread'] =
          m == me ? 0 : ServerValue.increment(1);
    }
    // Chatting with someone adds them to your contacts.
    if (!t.isGroup && peer != null) up['contacts/$me/$peer'] = true;
    await _r().update(up);
  }

  static Future<void> clearUnread(String chatId) async {
    if ((_unread[chatId] ?? 0) != 0) {
      await _uc(chatId).update({'unread': 0});
    }
  }

  static Future<void> markRead(String chatId, List<String> ids) async {
    final list = _msgs[chatId];
    if (list == null) return;
    final up = <String, Object?>{};
    for (final m in list) {
      if (ids.contains(m.id) && !m.read) {
        up['messages/$chatId/${m.id}/read'] = true;
      }
    }
    if (up.isNotEmpty) await _r().update(up);
  }

  // ---------------- Chat themes ----------------
  static Stream<String> chatThemeStream(String chatId) =>
      _derive(() => _chatThemes[chatId] ?? 'default');

  static Future<void> setChatTheme(
      String chatId, String themeId, String themeName) async {
    await _uc(chatId).update({'theme': themeId == 'default' ? null : themeId});
    final chat = _chats[chatId];
    if (chat != null && chat.lastTime > 0) {
      final who = _users[me]?.name ?? 'Someone';
      final id = _r('messages/$chatId').push().key!;
      await _r('messages/$chatId/$id').set({
        'senderId': me,
        'senderName': who,
        'type': 'system',
        'text': themeId == 'default'
            ? '$who reset the chat theme'
            : '$who changed the theme to $themeName',
        'url': '',
        'fileName': '',
        'duration': 0,
        'time': _now(),
        'read': true,
      });
    }
  }

  // ---------------- Chat settings, pins, reactions ----------------
  static ChatPrefs prefsNow(String chatId) =>
      _prefs[chatId] ?? const ChatPrefs();

  static Stream<ChatPrefs> prefsStream(String chatId) =>
      _derive(() => prefsNow(chatId));

  static Future<void> updatePrefs(
      String chatId, ChatPrefs Function(ChatPrefs) change) async {
    final p = change(prefsNow(chatId));
    await _uc(chatId).update({'prefs': _prefsTo(p)});
  }

  static Stream<Set<String>> pinnedStream(String chatId) =>
      _derive(() => Set<String>.of(_pinned[chatId] ?? const <String>{}));

  static Future<void> togglePin(String chatId, String msgId) async {
    final ref = _r('chats/$chatId/pinned/$msgId');
    if (_pinned[chatId]?.contains(msgId) ?? false) {
      await ref.remove();
    } else {
      await ref.set(true);
    }
  }

  static Stream<Map<String, String>> reactionsStream(String chatId) => _derive(
      () => Map<String, String>.of(_reactions[chatId] ?? const <String, String>{}));

  static Future<void> toggleReaction(
      String chatId, String msgId, String emoji) async {
    final ref = _r('chats/$chatId/reactions/$msgId');
    if (_reactions[chatId]?[msgId] == emoji) {
      await ref.remove();
    } else {
      await ref.set(emoji);
    }
  }

  static Future<void> deleteMessage(String chatId, String msgId) async {
    final real = (_msgs[chatId] ?? const <Message>[])
        .where((m) => m.id != msgId && m.type != 'system')
        .toList();
    final up = <String, Object?>{
      'messages/$chatId/$msgId': null,
      'chats/$chatId/pinned/$msgId': null,
      'chats/$chatId/reactions/$msgId': null,
      'chats/$chatId/lastMessage':
          real.isEmpty ? '' : _preview(real.last.type, real.last.text),
    };
    if (real.isNotEmpty) up['chats/$chatId/lastTime'] = real.last.time;
    await _r().update(up);
  }

  /// Deletes the chat for ME only. The other people keep it, and it comes back
  /// (with only the new messages) when somebody writes again.
  static Future<void> deleteChat(String chatId) async {
    if (activeChatId == chatId) activeChatId = null;
    await _uc(chatId).update({
      'clearedAt': _now(),
      'unread': 0,
      'prefs': null,
      'theme': null,
      'pinned': null,
      'archived': null,
      'trashed': null,
      'archivedAt': null,
      'nicks': null,
    });
  }

  /// Leave a group: you are removed from its members and the others see it.
  static Future<void> leaveGroup(String chatId) async {
    final name = _users[me]?.name ?? 'Someone';
    final now = _now();
    try {
      final id = _r('messages/$chatId').push().key!;
      await _r().update(<String, Object?>{
        'messages/$chatId/$id': {
          'senderId': me,
          'senderName': name,
          'type': 'system',
          'text': '$name left the group',
          'url': '',
          'fileName': '',
          'duration': 0,
          'time': now,
          'read': true,
        },
        'chats/$chatId/lastMessage': '$name left the group',
        'chats/$chatId/lastTime': now,
      });
      await _r('chats/$chatId/members/$me').remove();
    } catch (_) {}
    if (activeChatId == chatId) activeChatId = null;
    await _r('userChats/$me/$chatId').remove();
  }

  // ---------------- Groups ----------------
  static Future<String> createGroup(String name, List<String> memberUids) async {
    final id = _r('chats').push().key!;
    final members = {...memberUids, me};
    final up = <String, Object?>{
      'chats/$id': {
        'isGroup': true,
        'groupName': name,
        'lastMessage': 'Group created',
        'lastTime': _now(),
        'createdBy': me,
        'members': {for (final m in members) m: true},
      },
    };
    for (final m in members) {
      up['userChats/$m/$id/unread'] = m == me ? 0 : 1;
    }
    await _r().update(up);
    return id;
  }

  static Future<List<String>> groupMembers(String chatId) async {
    final cached = _chats[chatId]?.members;
    if (cached != null && cached.isNotEmpty) return List<String>.of(cached);
    try {
      final s = await _r('chats/$chatId/members').get();
      return _map(s.value).keys.toList();
    } catch (_) {
      return <String>[];
    }
  }

  // ---------------- Calls ----------------
  static Future<void> logCall({
    required String peerId,
    required bool video,
    required bool outgoing,
    required String status,
    required int duration,
  }) async {
    await _r('callLogs/$me').push().set({
      'peerId': peerId,
      'outgoing': outgoing,
      'video': video,
      'time': _now(),
      'status': status,
      'duration': duration,
    });
  }

  static Stream<List<CallLog>> callLogs() =>
      _derive(() => List<CallLog>.of(_logs));
}
