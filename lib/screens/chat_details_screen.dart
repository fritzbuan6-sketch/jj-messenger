import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/models.dart';
import '../services/db_service.dart';
import '../widgets/common.dart';
import '../widgets/message_bubble.dart';
import 'create_group_screen.dart';
import 'chat_menu.dart';
import 'chat_tools_screens.dart';
import 'customize_screen.dart';
import 'profile_view_screen.dart';
import 'qr_screens.dart';

/// Conversation info: media, pinned messages, customize, actions, privacy.
class ChatDetailsScreen extends StatefulWidget {
  final String chatId;
  final bool isGroup;
  final String? peerId;
  final String groupName;

  const ChatDetailsScreen({
    super.key,
    required this.chatId,
    required this.isGroup,
    this.peerId,
    this.groupName = '',
  });

  @override
  State<ChatDetailsScreen> createState() => _ChatDetailsScreenState();
}

class _ChatDetailsScreenState extends State<ChatDetailsScreen> {
  late final Stream<List<Message>> _msgs = Db.messages(widget.chatId);
  late final Stream<ChatPrefs> _prefs = Db.prefsStream(widget.chatId);
  late final Stream<Set<String>> _pins = Db.pinnedStream(widget.chatId);
  List<String> _members = [];

  @override
  void initState() {
    super.initState();
    if (widget.isGroup) {
      Db.groupMembers(widget.chatId).then((m) {
        if (mounted) setState(() => _members = m);
      });
    }
  }

  void _go(Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  void _customize(int tab) =>
      _go(CustomizeScreen(chatId: widget.chatId, initialTab: tab));

  Future<void> _confirmDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete chat?'),
        content: const Text(
            'The chat will be moved to Archive first. To remove it for good, open Archive and delete it there.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Delete',
                  style: TextStyle(color: AppColors.danger))),
        ],
      ),
    );
    if (ok == true) {
      await Db.archiveChat(widget.chatId, deleted: true);
      if (mounted) {
        showToast(context, 'Moved to Archive');
        Navigator.pop(context, 'deleted');
      }
    }
  }

  void _encryptionInfo() {
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('End-to-end encryption'),
        content: const Text(
            'Messages are saved on this device only and are not end-to-end '
            'encrypted yet.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('OK')),
        ],
      ),
    );
  }

  // ---------------- pieces ----------------
  Widget _section(String title) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 4),
        child: Text(title,
            style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 14,
                color: AppColors.muted)),
      );

  Widget _tile(IconData icon, String title,
          {String? subtitle,
          Widget? trailing,
          VoidCallback? onTap,
          Color? color}) =>
      ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
        leading: Icon(icon, color: color ?? AppColors.text),
        title: Text(title,
            style: TextStyle(
                color: color ?? AppColors.text, fontWeight: FontWeight.w600)),
        subtitle: subtitle == null
            ? null
            : Text(subtitle, style: TextStyle(color: AppColors.muted)),
        trailing: trailing,
        onTap: onTap,
      );

  Widget _headerBody(String photo, String name, String sub, bool group) =>
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: Column(
          children: [
            UserAvatar(photoUrl: photo, name: name, radius: 40, isGroup: group),
            const SizedBox(height: 10),
            Text(name,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            if (sub.isNotEmpty)
              Text(sub, style: TextStyle(color: AppColors.muted)),
          ],
        ),
      );

  Widget _header() {
    if (widget.isGroup) {
      return _headerBody(
          '', widget.groupName, '${_members.length} members', true);
    }
    return UserBuilder(
      uid: widget.peerId ?? '',
      builder: (c, u) => _headerBody(
          u?.photoUrl ?? '',
          Db.nicknameFor(widget.chatId, widget.peerId ?? '') ?? u?.name ?? '',
          u == null ? '' : presenceText(u),
          false),
    );
  }

  Widget _actionButton(IconData icon, String label, VoidCallback onTap) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          width: 82,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                    color: AppColors.field, shape: BoxShape.circle),
                child: Icon(icon, color: AppColors.text),
              ),
              const SizedBox(height: 6),
              Text(label, style: const TextStyle(fontSize: 13.5)),
            ],
          ),
        ),
      );

  /// Messenger-style buttons under the name:
  /// chat with a person: Profile, Nicknames, Search, Customize
  /// group chat:         Add, Nicknames, Search, Customize
  Widget _actions() => Padding(
        padding: const EdgeInsets.fromLTRB(8, 14, 8, 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            if (widget.isGroup)
              _actionButton(Icons.person_add_alt_1, 'Add', () async {
                await showAddMembersSheet(context, widget.chatId);
                final m = await Db.groupMembers(widget.chatId);
                if (mounted) setState(() => _members = m);
              })
            else if ((widget.peerId ?? '').isNotEmpty)
              _actionButton(Icons.person_outline, 'Profile',
                  () => _go(ProfileViewScreen(uid: widget.peerId!))),
            _actionButton(Icons.text_fields, 'Nicknames', () async {
              await Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => NicknamesScreen(
                          chatId: widget.chatId,
                          isGroup: widget.isGroup,
                          peerId: widget.peerId)));
              if (mounted) setState(() {});
            }),
            _actionButton(
                Icons.search,
                'Search',
                () => _go(ChatSearchScreen(chatId: widget.chatId))),
            _actionButton(Icons.palette_outlined, 'Customize',
                () => _customize(0)),
          ],
        ),
      );

  Widget _mediaPreview(List<Message> msgs) {
    final images = msgs
        .where((m) => m.type == 'image' && Db.bytesFor(m.url) != null)
        .toList()
        .reversed
        .take(4)
        .toList();
    void open() => _go(SharedMediaScreen(chatId: widget.chatId));
    if (images.isEmpty) {
      return InkWell(
        onTap: open,
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          height: 110,
          decoration: BoxDecoration(
              color: AppColors.field, borderRadius: BorderRadius.circular(18)),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.photo_library_outlined,
                    color: AppColors.muted, size: 32),
                const SizedBox(height: 6),
                Text('Photos you share will show here',
                    style: TextStyle(color: AppColors.muted)),
              ],
            ),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: SizedBox(
        height: 120,
        child: Row(
          children: [
            for (var i = 0; i < images.length; i++)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: i == images.length - 1 ? 0 : 6),
                  child: GestureDetector(
                    onTap: open,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.memory(
                        Db.bytesFor(images[i].url)!,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    final peer = widget.peerId == null ? null : Db.userNow(widget.peerId!);
    final firstName = (peer?.name ?? 'friend').split(' ').first;
    return Scaffold(
      appBar: AppBar(),
      body: StreamBuilder<ChatPrefs>(
        stream: _prefs,
        initialData: Db.prefsNow(widget.chatId),
        builder: (context, ps) {
          final prefs = ps.data ?? const ChatPrefs();
          return StreamBuilder<List<Message>>(
            stream: _msgs,
            builder: (context, ms) {
              final msgs = ms.data ?? const <Message>[];
              return StreamBuilder<Set<String>>(
                stream: _pins,
                builder: (context, pn) {
                  final pins = pn.data ?? const <String>{};
                  return ListView(
                    padding: const EdgeInsets.only(bottom: 30),
                    children: [
                      _header(),
                      _actions(),
                      _section('Chat info'),
                      _mediaPreview(msgs),
                      _tile(Icons.photo_library_outlined,
                          'View all media, files & links',
                          onTap: () =>
                              _go(SharedMediaScreen(chatId: widget.chatId))),
                      _tile(Icons.push_pin_outlined, 'Pinned messages',
                          trailing: pins.isEmpty
                              ? null
                              : Text('${pins.length}',
                                  style: TextStyle(
                                      color: AppColors.muted,
                                      fontWeight: FontWeight.w700)),
                          onTap: () =>
                              _go(PinnedMessagesScreen(chatId: widget.chatId))),
                      _section('Customize'),
                      _tile(Icons.palette_outlined, 'Theme',
                          onTap: () => _customize(0)),
                      _tile(Icons.add_reaction_outlined, 'Quick reaction',
                          trailing: Text(prefs.quickReaction,
                              style: const TextStyle(fontSize: 24)),
                          onTap: () => _customize(1)),
                      _tile(Icons.auto_awesome_outlined, 'Word effects',
                          trailing: prefs.effects.isEmpty
                              ? null
                              : Text('${prefs.effects.length}',
                                  style: TextStyle(
                                      color: AppColors.muted,
                                      fontWeight: FontWeight.w700)),
                          onTap: () => _customize(2)),
                      _section('Actions'),
                      if (!widget.isGroup && widget.peerId != null)
                        _tile(Icons.group_add_outlined,
                            'Create group chat with $firstName',
                            onTap: () => _go(CreateGroupScreen(
                                initialMembers: [widget.peerId!]))),
                      SwitchListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 20),
                        secondary:
                            Icon(Icons.download_outlined, color: AppColors.text),
                        title: Text('Auto-save photos',
                            style: TextStyle(
                                color: AppColors.text,
                                fontWeight: FontWeight.w600)),
                        subtitle: Text('Save photos you receive in this chat',
                            style: TextStyle(color: AppColors.muted)),
                        value: prefs.autoSave,
                        onChanged: (v) => Db.updatePrefs(
                            widget.chatId, (p) => p.copyWith(autoSave: v)),
                      ),
                      SwitchListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 20),
                        secondary: Icon(Icons.notifications_off_outlined,
                            color: AppColors.text),
                        title: Text('Mute notifications',
                            style: TextStyle(
                                color: AppColors.text,
                                fontWeight: FontWeight.w600)),
                        value: prefs.muted,
                        onChanged: (v) => Db.updatePrefs(
                            widget.chatId, (p) => p.copyWith(muted: v)),
                      ),
                      if (!widget.isGroup && peer != null)
                        _tile(Icons.share_outlined, 'Share contact',
                            onTap: () => _go(MyQrScreen(user: peer))),
                      if (widget.isGroup) ...[
                        _section('Members (${_members.length})'),
                        for (final id in _members)
                          UserBuilder(
                            uid: id,
                            builder: (c, u) => ListTile(
                              contentPadding:
                                  const EdgeInsets.symmetric(horizontal: 20),
                              leading: UserAvatar(
                                  photoUrl: u?.photoUrl ?? '',
                                  name: u?.name ?? '?',
                                  radius: 20),
                              title: Text(
                                  id == Db.me
                                      ? 'You'
                                      : (Db.nicknameFor(widget.chatId, id) ??
                                          u?.name ??
                                          '...'),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600)),
                            ),
                          ),
                      ],
                      _section('Privacy & support'),
                      _tile(Icons.lock_outline, 'End-to-end encryption',
                          subtitle: 'Not available yet',
                          onTap: _encryptionInfo),
                      _tile(Icons.delete_outline, 'Delete chat',
                          color: AppColors.danger, onTap: _confirmDelete),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

// ======================================================= Media, files & links
class SharedMediaScreen extends StatefulWidget {
  final String chatId;
  const SharedMediaScreen({super.key, required this.chatId});

  @override
  State<SharedMediaScreen> createState() => _SharedMediaScreenState();
}

class _SharedMediaScreenState extends State<SharedMediaScreen> {
  late final Stream<List<Message>> _stream = Db.messages(widget.chatId);
  static final RegExp _linkRe = RegExp(r'https?://[^\s]+');

  Widget _empty(IconData icon, String text) =>
      SectionEmpty(icon: icon, text: text);

  Widget _media(List<Message> msgs) {
    final images = msgs
        .where((m) => m.type == 'image' && Db.bytesFor(m.url) != null)
        .toList()
        .reversed
        .toList();
    if (images.isEmpty) {
      return _empty(Icons.photo_library_outlined, 'No photos shared yet.');
    }
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3, mainAxisSpacing: 4, crossAxisSpacing: 4),
      itemCount: images.length,
      itemBuilder: (c, i) => GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ImageViewerScreen(
                url: images[i].url, title: images[i].senderName),
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.memory(Db.bytesFor(images[i].url)!, fit: BoxFit.cover),
        ),
      ),
    );
  }

  Widget _files(List<Message> msgs) {
    final files = msgs.where((m) => m.type == 'file').toList().reversed.toList();
    if (files.isEmpty) {
      return _empty(Icons.insert_drive_file_outlined, 'No files shared yet.');
    }
    return ListView.builder(
      itemCount: files.length,
      itemBuilder: (c, i) => ListTile(
        leading: const Icon(Icons.insert_drive_file, color: AppColors.blue),
        title: Text(files[i].fileName,
            maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text('${files[i].senderName} - ${listTime(files[i].time)}',
            style: TextStyle(color: AppColors.muted)),
        onTap: () => showToast(context,
            'File downloads are not available yet.'),
      ),
    );
  }

  Widget _links(List<Message> msgs) {
    final links = <MapEntry<String, int>>[];
    for (final m in msgs.reversed) {
      if (m.type != 'text') continue;
      for (final match in _linkRe.allMatches(m.text)) {
        links.add(MapEntry(match.group(0)!, m.time));
      }
    }
    if (links.isEmpty) {
      return _empty(Icons.link, 'No links shared yet.');
    }
    return ListView.builder(
      itemCount: links.length,
      itemBuilder: (c, i) => ListTile(
        leading: const Icon(Icons.link, color: AppColors.blue),
        title: Text(links[i].key,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.blue)),
        subtitle: Text(listTime(links[i].value),
            style: TextStyle(color: AppColors.muted)),
        onTap: () async {
          await Clipboard.setData(ClipboardData(text: links[i].key));
          if (context.mounted) showToast(context, 'Link copied');
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Media, files & links'),
          bottom: TabBar(
            labelColor: AppColors.blue,
            unselectedLabelColor: AppColors.muted,
            indicatorColor: AppColors.blue,
            tabs: const [
              Tab(text: 'Media'),
              Tab(text: 'Files'),
              Tab(text: 'Links'),
            ],
          ),
        ),
        body: StreamBuilder<List<Message>>(
          stream: _stream,
          builder: (context, snap) {
            final msgs = snap.data ?? const <Message>[];
            return TabBarView(
              children: [_media(msgs), _files(msgs), _links(msgs)],
            );
          },
        ),
      ),
    );
  }
}

// ============================================================ Pinned messages
class PinnedMessagesScreen extends StatefulWidget {
  final String chatId;
  const PinnedMessagesScreen({super.key, required this.chatId});

  @override
  State<PinnedMessagesScreen> createState() => _PinnedMessagesScreenState();
}

class _PinnedMessagesScreenState extends State<PinnedMessagesScreen> {
  late final Stream<List<Message>> _msgs = Db.messages(widget.chatId);
  late final Stream<Set<String>> _pins = Db.pinnedStream(widget.chatId);

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Pinned messages')),
      body: StreamBuilder<List<Message>>(
        stream: _msgs,
        builder: (context, ms) => StreamBuilder<Set<String>>(
          stream: _pins,
          builder: (context, pn) {
            final pins = pn.data ?? const <String>{};
            final list = (ms.data ?? const <Message>[])
                .where((m) => pins.contains(m.id))
                .toList()
                .reversed
                .toList();
            if (list.isEmpty) {
              return const SectionEmpty(
                  icon: Icons.push_pin_outlined,
                  text:
                      'No pinned messages.\nPress and hold a message, then choose Pin.');
            }
            return ListView.separated(
              itemCount: list.length,
              separatorBuilder: (c, i) =>
                  Divider(height: 1, indent: 20, color: AppColors.divider),
              itemBuilder: (c, i) {
                final m = list[i];
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                  leading: const Icon(Icons.push_pin, color: AppColors.blue),
                  title: Text(m.senderName,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(messagePreview(m),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: AppColors.muted)),
                  trailing: IconButton(
                    tooltip: 'Unpin',
                    icon: Icon(Icons.push_pin_outlined, color: AppColors.muted),
                    onPressed: () => Db.togglePin(widget.chatId, m.id),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
