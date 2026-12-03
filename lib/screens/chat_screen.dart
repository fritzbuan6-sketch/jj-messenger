import 'dart:async';
import 'dart:typed_data';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import '../core/actions.dart';
import '../core/chat_themes.dart';
import '../core/config.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/models.dart';
import '../services/db_service.dart';
import '../widgets/common.dart';
import '../widgets/message_bubble.dart';
import 'camera_capture_screen.dart';
import 'chat_details_screen.dart';
import 'customize_screen.dart';

enum _Panel { none, emoji, stickers }

class ChatScreen extends StatefulWidget {
  final String chatId;
  final bool isGroup;
  final String? peerId;
  final String groupName;

  const ChatScreen({
    super.key,
    required this.chatId,
    required this.isGroup,
    this.peerId,
    this.groupName = '',
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _ctrl = TextEditingController();
  final FocusNode _focus = FocusNode();
  final AudioRecorder _recorder = AudioRecorder();

  StreamSubscription<List<Message>>? _msgSub;
  StreamSubscription<AppUser?>? _peerSub;
  StreamSubscription<String>? _themeSub;
  String _themeId = 'default';
  bool _burst = false;
  int _burstId = 0;
  List<String> _burstEmojis = const [];
  StreamSubscription<ChatPrefs>? _prefsSub;
  StreamSubscription<Set<String>>? _pinSub;
  StreamSubscription<Map<String, String>>? _reactSub;
  ChatPrefs _prefs = const ChatPrefs();
  Set<String> _pinned = {};
  Map<String, String> _reactions = {};
  final Set<String> _seenIds = {};
  bool _firstLoad = true;

  ChatTheme get _theme => chatThemeById(_themeId);

  /// Accent color of the chat: the theme's bubble color (blue by default).
  Color get _accent =>
      _theme.bubble.isNotEmpty ? _theme.bubble.first : AppColors.blue;

  List<Message> _msgs = [];
  List<String> _members = [];
  AppUser? _meUser;
  AppUser? _peer;
  _Panel _panel = _Panel.none;

  bool _recording = false;
  bool _sending = false;
  int _recSecs = 0;
  DateTime? _recStart;
  Timer? _recTimer;

  @override
  void initState() {
    super.initState();
    Db.activeChatId = widget.chatId;
    if (widget.isGroup) {
      Db.groupMembers(widget.chatId).then((m) {
        if (mounted) setState(() => _members = m);
      });
    } else {
      _members = [Db.me, widget.peerId!];
      _peerSub = Db.userStream(widget.peerId!).listen((u) {
        if (mounted) setState(() => _peer = u);
      });
    }
    Db.getUser(Db.me).then((u) => _meUser = u);
    _msgSub = Db.messages(widget.chatId).listen(_onMessages);
    _themeSub = Db.chatThemeStream(widget.chatId).listen((id) {
      if (mounted) setState(() => _themeId = id);
    });
    _prefsSub = Db.prefsStream(widget.chatId).listen((p) {
      if (mounted) setState(() => _prefs = p);
    });
    _pinSub = Db.pinnedStream(widget.chatId).listen((p) {
      if (mounted) setState(() => _pinned = p);
    });
    _reactSub = Db.reactionsStream(widget.chatId).listen((r) {
      if (mounted) setState(() => _reactions = r);
    });
    _focus.addListener(() {
      if (_focus.hasFocus && _panel != _Panel.none) {
        setState(() => _panel = _Panel.none);
      }
    });
  }

  @override
  void dispose() {
    if (Db.activeChatId == widget.chatId) {
      Db.activeChatId = null;
    }
    _msgSub?.cancel();
    _peerSub?.cancel();
    _themeSub?.cancel();
    _prefsSub?.cancel();
    _pinSub?.cancel();
    _reactSub?.cancel();
    _recTimer?.cancel();
    _recorder.dispose();
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onMessages(List<Message> list) {
    if (!mounted) return;
    final fresh = list.where((m) => !_seenIds.contains(m.id)).toList();
    for (final m in list) {
      _seenIds.add(m.id);
    }
    setState(() => _msgs = list);
    if (!_firstLoad) _checkWordEffects(fresh);
    _firstLoad = false;
    Db.clearUnread(widget.chatId);
    if (!widget.isGroup && (_meUser?.readReceipts ?? true)) {
      final ids = list
          .where((m) => m.senderId != Db.me && !m.read)
          .map((m) => m.id)
          .toList();
      if (ids.isNotEmpty) Db.markRead(widget.chatId, ids);
    }
  }

  // ---------------- Word effects ----------------
  void _checkWordEffects(List<Message> fresh) {
    final effects = Db.prefsNow(widget.chatId).effects;
    if (effects.isEmpty) return;
    for (final m in fresh) {
      if (m.type != 'text') continue;
      final text = m.text.toLowerCase();
      for (final e in effects) {
        final re =
            RegExp('(^|[^a-z0-9])${RegExp.escape(e.word)}(\$|[^a-z0-9])');
        if (re.hasMatch(text)) {
          setState(() {
            _burstEmojis = [e.emoji];
            _burstId++;
            _burst = true;
          });
          return;
        }
      }
    }
  }

  void _toast(String msg) {
    if (mounted) showToast(context, msg);
  }

  // ---------------- Sending ----------------
  Future<void> _send({
    required String type,
    String text = '',
    String url = '',
    String fileName = '',
    int duration = 0,
  }) async {
    try {
      if (widget.isGroup && _members.isEmpty) {
        _members = await Db.groupMembers(widget.chatId);
      }
      final name = widget.isGroup ? widget.groupName : '';
      await Db.sendMessage(
        ChatTarget(
          chatId: widget.chatId,
          isGroup: widget.isGroup,
          members: _members,
          peerId: widget.peerId,
          groupName: name,
        ),
        type: type,
        text: text,
        url: url,
        fileName: fileName,
        duration: duration,
      );
    } catch (e) {
      _toast('Could not send message: $e');
    }
  }

  Future<void> _sendText() async {
    final t = _ctrl.text.trim();
    if (t.isEmpty) return;
    _ctrl.clear();
    await _send(type: 'text', text: t);
  }

  Future<void> _sendBytes(Uint8List bytes, String type, String name,
      {int duration = 0, String? contentType}) async {
    setState(() => _sending = true);
    try {
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final url = await Db.upload('chats/${widget.chatId}/$stamp-$name', bytes,
          contentType: contentType);
      await _send(type: type, url: url, fileName: name, duration: duration);
    } catch (e) {
      _toast('Upload failed: $e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final x = await ImagePicker()
        .pickImage(
            source: source,
            imageQuality: AppConfig.useStorage ? 80 : 70,
            maxWidth: AppConfig.useStorage ? 1600 : 1024);
    if (x == null) return;
    await _sendBytes(await x.readAsBytes(), 'image', x.name,
        contentType: x.mimeType ?? 'image/jpeg');
  }

  /// Live camera: selfie or a picture, then Retake / Send.
  Future<void> _takePhoto() async {
    final x = await Navigator.push<XFile>(
      context,
      MaterialPageRoute(
          fullscreenDialog: true, builder: (_) => const CameraCaptureScreen()),
    );
    if (x == null) return;
    await _sendBytes(await x.readAsBytes(), 'image',
        'photo_${DateTime.now().millisecondsSinceEpoch}.jpg',
        contentType: 'image/jpeg');
  }

  Future<void> _pickFile() async {
    final r = await FilePicker.platform.pickFiles(withData: true);
    if (r == null) return;
    final f = r.files.single;
    if (f.bytes == null) {
      _toast('Could not read that file.');
      return;
    }
    await _sendBytes(f.bytes!, 'file', f.name);
  }

  Future<void> _sendSticker(StickerDef s) async {
    setState(() => _panel = _Panel.none);
    await _send(type: 'sticker', text: '${s.emoji}|${s.caption}');
  }

  // ---------------- Voice messages ----------------
  Future<void> _startRec() async {
    if (_recording) return;
    if (!await _recorder.hasPermission()) {
      _toast('Microphone permission is required.');
      return;
    }
    var path = '';
    if (!kIsWeb) {
      final dir = await getTemporaryDirectory();
      path = '${dir.path}/vm_${DateTime.now().millisecondsSinceEpoch}.m4a';
    }
    await _recorder.start(
        RecordConfig(encoder: kIsWeb ? AudioEncoder.opus : AudioEncoder.aacLc),
        path: path);
    _recStart = DateTime.now();
    _recSecs = 0;
    _recTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _recSecs++);
    });
    setState(() => _recording = true);
  }

  /// Stop button: ends the recording and sends it.
  Future<void> _stopRec() async {
    if (!_recording) return;
    _recTimer?.cancel();
    setState(() => _recording = false);
    final path = await _recorder.stop();
    final secs = DateTime.now().difference(_recStart!).inSeconds;
    if (path == null) return;
    if (secs < 1) {
      _toast('Too short. Tap the mic, speak, then tap the stop button.');
      return;
    }
    final bytes = await XFile(path).readAsBytes();
    await _sendBytes(bytes, 'voice',
        kIsWeb ? 'voice_message.webm' : 'voice_message.m4a',
        duration: secs, contentType: kIsWeb ? 'audio/webm' : 'audio/mp4');
  }

  /// Trash button: throws the recording away.
  Future<void> _cancelRec() async {
    if (!_recording) return;
    _recTimer?.cancel();
    setState(() => _recording = false);
    try {
      await _recorder.cancel();
    } catch (_) {}
  }

  // ---------------- UI ----------------
  void _showAttach() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _attachItem(c, Icons.photo_library, 'Gallery', const Color(0xFF1E6BFF),
                  () => _pickImage(ImageSource.gallery)),
              _attachItem(c, Icons.photo_camera, 'Camera', const Color(0xFF8E2DE2),
                  _takePhoto),
              _attachItem(c, Icons.insert_drive_file, 'File', const Color(0xFFFF8F00),
                  _pickFile),
              _attachItem(c, Icons.emoji_emotions, 'Stickers', const Color(0xFFE91E63),
                  () => setState(() {
                        _focus.unfocus();
                        _panel = _Panel.stickers;
                      })),
            ],
          ),
        ),
      ),
    );
  }

  Widget _attachItem(BuildContext c, IconData icon, String label, Color color,
      VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        Navigator.pop(c);
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: color.withOpacity(0.12),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontSize: 12.5)),
          ],
        ),
      ),
    );
  }

  Future<void> _openCustomize([int tab = 0]) async {
    final picked = await Navigator.push<ChatTheme>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            CustomizeScreen(chatId: widget.chatId, initialTab: tab),
      ),
    );
    if (picked != null && picked.burst.isNotEmpty && mounted) {
      setState(() {
        _burstEmojis = picked.burst;
        _burstId++;
        _burst = true;
      });
    }
  }

  Future<void> _openDetails() async {
    final r = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => ChatDetailsScreen(
          chatId: widget.chatId,
          isGroup: widget.isGroup,
          peerId: widget.peerId,
          groupName: widget.groupName,
        ),
      ),
    );
    if (r == 'deleted' && mounted) {
      Navigator.pop(context);
    } else if (mounted) {
      setState(() {}); // nickname may have changed
    }
  }

  void _quickReact(Message m) {
    if (m.type == 'system') return;
    Db.toggleReaction(widget.chatId, m.id, _prefs.quickReaction);
  }

  void _messageActions(Message m) {
    if (m.type == 'system') return;
    final options =
        <String>{_prefs.quickReaction, '👍', '❤️', '😂', '😮', '😢', '🙏'}
            .toList();
    final pinned = _pinned.contains(m.id);
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (final e in options)
                    InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () {
                        Navigator.pop(c);
                        Db.toggleReaction(widget.chatId, m.id, e);
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Text(e, style: const TextStyle(fontSize: 28)),
                      ),
                    ),
                ],
              ),
            ),
            const Divider(),
            if (m.type == 'text')
              ListTile(
                leading: const Icon(Icons.copy, color: AppColors.blue),
                title: const Text('Copy'),
                onTap: () async {
                  Navigator.pop(c);
                  await Clipboard.setData(ClipboardData(text: m.text));
                  _toast('Message copied');
                },
              ),
            ListTile(
              leading: Icon(pinned ? Icons.push_pin_outlined : Icons.push_pin,
                  color: AppColors.blue),
              title: Text(pinned ? 'Unpin' : 'Pin'),
              onTap: () {
                Navigator.pop(c);
                Db.togglePin(widget.chatId, m.id);
              },
            ),
            ListTile(
              leading:
                  const Icon(Icons.delete_outline, color: AppColors.danger),
              title: const Text('Delete for me',
                  style: TextStyle(color: AppColors.danger)),
              onTap: () {
                Navigator.pop(c);
                Db.deleteMessage(widget.chatId, m.id);
              },
            ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }

  Widget _pinnedBanner() {
    final pinnedMsgs = _msgs.where((m) => _pinned.contains(m.id)).toList();
    if (pinnedMsgs.isEmpty) return const SizedBox.shrink();
    final m = pinnedMsgs.last;
    return Material(
      color: AppColors.surface.withOpacity(0.96),
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => PinnedMessagesScreen(chatId: widget.chatId)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            children: [
              const Icon(Icons.push_pin, size: 18, color: AppColors.blue),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        pinnedMsgs.length > 1
                            ? 'Pinned messages (${pinnedMsgs.length})'
                            : 'Pinned message',
                        style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.blue)),
                    Text(messagePreview(m),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13.5, color: AppColors.text)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _appBar() {
    final nick =
        widget.isGroup ? null : Db.nicknameFor(widget.chatId, widget.peerId ?? '');
    final title = widget.isGroup ? widget.groupName : (nick ?? _peer?.name ?? '');
    final subtitle = widget.isGroup
        ? '${_members.length} members'
        : (_peer == null ? '' : presenceText(_peer!));
    final isOnline = !widget.isGroup && (_peer?.showOnline ?? false) && (_peer?.online ?? false);
    return AppBar(
      titleSpacing: 0,
      title: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _openDetails,
        child: Row(
        children: [
          UserAvatar(
            photoUrl: _peer?.photoUrl ?? '',
            name: title,
            radius: 20,
            isGroup: widget.isGroup,
            showOnline: isOnline,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 16.5, fontWeight: FontWeight.w700)),
                if (subtitle.isNotEmpty)
                  Text(subtitle,
                      style: TextStyle(
                          fontSize: 12,
                          color: isOnline ? AppColors.online : AppColors.muted)),
              ],
            ),
          ),
        ],
        ),
      ),
      actions: [
        IconButton(
          tooltip: 'Customize chat',
          icon: const Icon(Icons.palette_outlined, color: AppColors.blue),
          onPressed: () => _openCustomize(),
        ),
        if (widget.isGroup) ...[
          IconButton(
            tooltip: 'Group voice call',
            icon: const Icon(Icons.call, color: AppColors.blue),
            onPressed: () => startGroupCall(context,
                chatId: widget.chatId, groupName: widget.groupName, video: false),
          ),
          IconButton(
            tooltip: 'Group video call',
            icon: const Icon(Icons.videocam, color: AppColors.blue),
            onPressed: () => startGroupCall(context,
                chatId: widget.chatId, groupName: widget.groupName, video: true),
          ),
        ],
        if (!widget.isGroup && _peer != null) ...[
          IconButton(
            icon: const Icon(Icons.call, color: AppColors.blue),
            onPressed: () => startCall(context, _peer!, video: false),
          ),
          IconButton(
            icon: const Icon(Icons.videocam, color: AppColors.blue),
            onPressed: () => startCall(context, _peer!, video: true),
          ),
        ],
        IconButton(
          tooltip: 'Chat info',
          icon: const Icon(Icons.info_outline, color: AppColors.blue),
          onPressed: _openDetails,
        ),
      ],
    );
  }

  Widget _messageList() {
    if (_msgs.isEmpty) {
      return const SectionEmpty(
          icon: Icons.waving_hand, text: 'No messages yet.\nSay hi! 👋');
    }
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      itemCount: _msgs.length,
      itemBuilder: (c, i) {
        final idx = _msgs.length - 1 - i;
        final m = _msgs[idx];
        final prev = idx > 0 ? _msgs[idx - 1] : null;
        final showDate = prev == null || !sameDay(prev.time, m.time);
        return Column(
          children: [
            if (showDate)
              Container(
                margin: const EdgeInsets.symmetric(vertical: 10),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                    color: AppColors.field,
                    borderRadius: BorderRadius.circular(12)),
                child: Text(dayLabel(m.time),
                    style: TextStyle(
                        fontSize: 12, color: AppColors.muted)),
              ),
            GestureDetector(
              behavior: HitTestBehavior.translucent,
              onLongPress: () => _messageActions(m),
              onDoubleTap: () => _quickReact(m),
              child: MessageBubble(
                  m: m,
                  isMe: m.senderId == Db.me,
                  isGroup: widget.isGroup,
                  chatTheme: _theme,
                  reaction: _reactions[m.id],
                  pinned: _pinned.contains(m.id)),
            ),
          ],
        );
      },
    );
  }

  Widget _inputBar() {
    if (_recording) {
      return Container(
        padding: const EdgeInsets.fromLTRB(8, 10, 12, 10),
        color: AppColors.surface,
        child: Row(
          children: [
            IconButton(
              tooltip: 'Delete recording',
              icon: const Icon(Icons.delete_outline, color: AppColors.danger),
              onPressed: _cancelRec,
            ),
            const Icon(Icons.fiber_manual_record,
                color: AppColors.danger, size: 16),
            const SizedBox(width: 6),
            Text('Recording  ${formatDuration(_recSecs)}',
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const Spacer(),
            Text('Tap stop to send',
                style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
            const SizedBox(width: 10),
            InkWell(
              onTap: _stopRec,
              borderRadius: BorderRadius.circular(28),
              child: Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(
                    color: Color(0xFFE53935), shape: BoxShape.circle),
                child: const Icon(Icons.stop, color: Colors.white),
              ),
            ),
          ],
        ),
      );
    }
    final accent = _accent;
    final quick = _prefs.quickReaction;
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 8, 8, 8),
      color: AppColors.surface,
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: _ctrl,
        builder: (c, v, _) {
          final typing = v.text.trim().isNotEmpty;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              IconButton(
                tooltip: 'More',
                icon: Icon(Icons.add_circle, color: accent, size: 30),
                onPressed: _sending ? null : _showAttach,
              ),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                      color: AppColors.field,
                      borderRadius: BorderRadius.circular(24)),
                  padding: const EdgeInsets.only(left: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _ctrl,
                          focusNode: _focus,
                          minLines: 1,
                          maxLines: 5,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                              hintText: 'Message',
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding:
                                  EdgeInsets.symmetric(vertical: 12)),
                        ),
                      ),
                      if (!typing)
                        IconButton(
                          tooltip: 'Photo',
                          icon: Icon(Icons.photo_outlined, color: accent),
                          onPressed: _sending
                              ? null
                              : () => _pickImage(ImageSource.gallery),
                        ),
                      if (!typing)
                        IconButton(
                          tooltip: 'Voice message',
                          icon: Icon(Icons.mic, color: accent),
                          onPressed: _sending ? null : _startRec,
                        ),
                      IconButton(
                        icon: Icon(
                            _panel == _Panel.emoji
                                ? Icons.keyboard
                                : Icons.emoji_emotions_outlined,
                            color: accent),
                        onPressed: () {
                          if (_panel == _Panel.emoji) {
                            setState(() => _panel = _Panel.none);
                            _focus.requestFocus();
                          } else {
                            _focus.unfocus();
                            setState(() => _panel = _Panel.emoji);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 4),
              typing
                  ? _circleButton(Icons.send, _sendText)
                  // The like button is your chat's quick reaction. Tap = send
                  // it, long-press = change it (Customize > Quick reaction).
                  : Tooltip(
                      message: 'Send $quick (hold to change)',
                      child: InkWell(
                        borderRadius: BorderRadius.circular(24),
                        onTap: () => _send(type: 'text', text: quick),
                        onLongPress: () => _openCustomize(1),
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: quick == '👍'
                              ? Icon(Icons.thumb_up, color: accent, size: 28)
                              : Text(quick,
                                  style: const TextStyle(fontSize: 28)),
                        ),
                      ),
                    ),
            ],
          );
        },
      ),
    );
  }

  Widget _circleButton(IconData icon, VoidCallback onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
              gradient: _theme.bubble.length >= 2
                  ? LinearGradient(colors: _theme.bubble)
                  : AppColors.gradient,
              shape: BoxShape.circle),
          child: Icon(icon, color: Colors.white),
        ),
      );

  Widget _bottomPanel() {
    if (_panel == _Panel.emoji) {
      return SizedBox(
        height: 280,
        child: EmojiPicker(
          textEditingController: _ctrl,
          config: Config(
            height: 280,
            emojiViewConfig: EmojiViewConfig(backgroundColor: AppColors.surface),
            categoryViewConfig: CategoryViewConfig(
              backgroundColor: AppColors.surface,
              indicatorColor: AppColors.blue,
              iconColor: AppColors.muted,
              iconColorSelected: AppColors.blue,
            ),
            bottomActionBarConfig: BottomActionBarConfig(
              backgroundColor: AppColors.surface,
              buttonColor: AppColors.surface,
              buttonIconColor: AppColors.muted,
            ),
            searchViewConfig:
                SearchViewConfig(backgroundColor: AppColors.surface),
          ),
        ),
      );
    }
    if (_panel == _Panel.stickers) {
      return Container(
        height: 280,
        color: AppColors.surface,
        child: GridView.builder(
          padding: const EdgeInsets.all(12),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4, mainAxisSpacing: 8, crossAxisSpacing: 8),
          itemCount: kStickers.length,
          itemBuilder: (c, i) {
            final s = kStickers[i];
            return InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _sendSticker(s),
              child: Container(
                decoration: BoxDecoration(
                    color: AppColors.field,
                    borderRadius: BorderRadius.circular(16)),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(s.emoji, style: const TextStyle(fontSize: 34)),
                    Text(s.caption,
                        style: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            );
          },
        ),
      );
    }
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    return PopScope(
      canPop: _panel == _Panel.none,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _panel = _Panel.none);
      },
      child: Scaffold(
        appBar: _appBar(),
        body: Stack(
          children: [
            Positioned.fill(child: ChatBackground(theme: _theme)),
            SafeArea(
              top: false,
              child: Column(
                children: [
                  _pinnedBanner(),
                  Expanded(child: _messageList()),
                  if (_sending) const LinearProgressIndicator(minHeight: 3),
                  _inputBar(),
                  _bottomPanel(),
                ],
              ),
            ),
            if (_burst)
              Positioned.fill(
                child: ParticleBurst(
                  key: ValueKey(_burstId),
                  emojis: _burstEmojis,
                  onDone: () {
                    if (mounted) setState(() => _burst = false);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
