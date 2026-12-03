import 'package:flutter/material.dart';
import '../core/actions.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/models.dart';
import '../services/db_service.dart';
import '../widgets/common.dart';
import 'archive_screen.dart';
import 'chat_menu.dart';
import 'create_group_screen.dart';
import 'privacy_screen.dart';
import 'profile_view_screen.dart';
import 'qr_screens.dart';
import 'search_users_screen.dart';

class ChatsTab extends StatefulWidget {
  const ChatsTab({super.key});

  @override
  State<ChatsTab> createState() => _ChatsTabState();
}

class _ChatsTabState extends State<ChatsTab> {
  int _tab = 0; // 0 chats, 1 groups, 2 calls
  late final Stream<List<ChatSummary>> _chats = Db.chatSummaries();
  late final Stream<List<CallLog>> _calls = Db.callLogs();
  late final Stream<List<AppUser>> _users = Db.contactUsers();
  late final Stream<int> _archivedCount = Db.archivedCount();

  void _openSearch() => Navigator.push(context,
      MaterialPageRoute(builder: (_) => const SearchUsersScreen()));

  void _openGroup() => Navigator.push(context,
      MaterialPageRoute(builder: (_) => const CreateGroupScreen()));

  void _newMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: CircleAvatar(
                  backgroundColor: AppColors.lightBlue,
                  child: Icon(Icons.chat, color: AppColors.blue)),
              title: const Text('New chat'),
              onTap: () {
                Navigator.pop(c);
                _openSearch();
              },
            ),
            ListTile(
              leading: CircleAvatar(
                  backgroundColor: AppColors.lightPurple,
                  child: Icon(Icons.group_add, color: AppColors.purple)),
              title: const Text('New group'),
              onTap: () {
                Navigator.pop(c);
                _openGroup();
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    return Scaffold(
      backgroundColor: AppColors.surface,
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.blue,
        shape: const CircleBorder(),
        onPressed: _newMenu,
        child: const Icon(Icons.edit, color: Colors.white),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _header(),
            _searchBar(),
            _activeRow(),
            _pills(),
            const SizedBox(height: 6),
            Expanded(child: _body()),
          ],
        ),
      ),
    );
  }

  void _openMyProfile() => Navigator.push(context,
      MaterialPageRoute(builder: (_) => ProfileViewScreen(uid: Db.me)));

  Widget _header() => Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 4, 4),
        child: Row(
          children: [
            // My profile picture: tap to see my profile.
            GestureDetector(
              onTap: _openMyProfile,
              child: UserBuilder(
                uid: Db.me,
                builder: (c, u) => UserAvatar(
                    photoUrl: u?.photoUrl ?? '',
                    name: u?.name ?? '',
                    radius: 20),
              ),
            ),
            const SizedBox(width: 10),
            ShaderMask(
              shaderCallback: (r) => AppColors.gradient.createShader(r),
              child: const Text('J&J Messenger',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      fontStyle: FontStyle.italic)),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.workspace_premium, color: Color(0xFFFFB300), size: 20),
            const Spacer(),
            IconButton(
                tooltip: 'New message',
                icon: const Icon(Icons.edit_square, color: AppColors.blue),
                onPressed: _newMenu),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: AppColors.blue),
              onSelected: (v) {
                if (v == 'profile') _openMyProfile();
                if (v == 'group') _openGroup();
                if (v == 'archive') {
                  Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const ArchiveScreen()));
                }
                if (v == 'privacy') {
                  Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const PrivacyScreen()));
                }
                if (v == 'qr') {
                  Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const MyQrScreen()));
                }
                if (v == 'theme') {
                  ThemeController.set(
                      AppColors.dark ? ThemeMode.light : ThemeMode.dark);
                }
                if (v == 'logout') confirmLogout(context);
              },
              itemBuilder: (c) => const [
                PopupMenuItem(value: 'profile', child: Text('My profile')),
                PopupMenuItem(value: 'group', child: Text('New group')),
                PopupMenuItem(value: 'archive', child: Text('Archive')),
                PopupMenuItem(value: 'privacy', child: Text('Privacy & Security')),
                PopupMenuItem(value: 'qr', child: Text('My QR code')),
                PopupMenuItem(value: 'theme', child: Text('Switch light / dark mode')),
                PopupMenuItem(value: 'logout', child: Text('Log out')),
              ],
            ),
          ],
        ),
      );

  /// Messenger-style search pill (tap to search people).
  Widget _searchBar() => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
        child: InkWell(
          onTap: _openSearch,
          borderRadius: BorderRadius.circular(26),
          child: Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
                color: AppColors.field,
                borderRadius: BorderRadius.circular(26)),
            child: Row(
              children: [
                Icon(Icons.search, color: AppColors.muted),
                const SizedBox(width: 10),
                Text('Search people',
                    style: TextStyle(color: AppColors.muted, fontSize: 16)),
                const Spacer(),
                Icon(Icons.qr_code_scanner, color: AppColors.muted),
              ],
            ),
          ),
        ),
      );

  /// Row of profile pictures: yours first, then people who are online.
  /// Tap = open the chat, long-press = see their profile.
  Widget _activeRow() => SizedBox(
        height: 100,
        child: StreamBuilder<List<AppUser>>(
          stream: _users,
          builder: (c, s) {
            final all = [...(s.data ?? const <AppUser>[])];
            bool on(AppUser u) => u.showOnline && u.online;
            all.sort((a, b) {
              if (on(a) != on(b)) return on(a) ? -1 : 1;
              return a.name.toLowerCase().compareTo(b.name.toLowerCase());
            });
            return ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              children: [
                _story(
                  UserBuilder(
                    uid: Db.me,
                    builder: (c, u) => UserAvatar(
                        photoUrl: u?.photoUrl ?? '',
                        name: u?.name ?? '',
                        radius: 29),
                  ),
                  'Your profile',
                  _openMyProfile,
                ),
                for (final u in all.take(15))
                  _story(
                    UserAvatar(
                        photoUrl: u.photoUrl,
                        name: u.name,
                        radius: 29,
                        showOnline: on(u)),
                    u.name.split(' ').first,
                    () => openChatWithUser(context, u),
                    onLong: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => ProfileViewScreen(uid: u.uid))),
                  ),
              ],
            );
          },
        ),
      );

  Widget _story(Widget avatar, String label, VoidCallback onTap,
          {VoidCallback? onLong}) =>
      InkWell(
        onTap: onTap,
        onLongPress: onLong,
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          width: 76,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              avatar,
              const SizedBox(height: 6),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, color: AppColors.text)),
            ],
          ),
        ),
      );

  Widget _pills() {
    const labels = ['Chats', 'Groups', 'Calls'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: List.generate(3, (i) {
          final sel = _tab == i;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: () => setState(() => _tab = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: sel ? AppColors.blue : AppColors.field,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Text(labels[i],
                      style: TextStyle(
                          color: sel ? Colors.white : AppColors.text,
                          fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _archiveTile() => StreamBuilder<int>(
        stream: _archivedCount,
        builder: (c, s) {
          final n = s.data ?? 0;
          if (n == 0) return const SizedBox.shrink();
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            leading: CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.field,
                child: Icon(Icons.archive_outlined, color: AppColors.blue)),
            title: const Text('Archive',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16.5)),
            trailing: Text('$n', style: TextStyle(color: AppColors.muted)),
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ArchiveScreen())),
          );
        },
      );

  Widget _body() {
    if (_tab == 2) return _callsList();
    return Column(
      children: [
        if (_tab == 0) _archiveTile(),
        Expanded(child: _chatsBody()),
      ],
    );
  }

  Widget _chatsBody() {
    return StreamBuilder<List<ChatSummary>>(
      stream: _chats,
      builder: (c, s) {
        if (!s.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final all = s.data!;
        final list = _tab == 1 ? all.where((x) => x.isGroup).toList() : all;
        if (list.isEmpty) {
          return SectionEmpty(
            icon: _tab == 1 ? Icons.groups_outlined : Icons.chat_bubble_outline,
            text: _tab == 1
                ? 'No groups yet.\nTap the pencil button to create one.'
                : 'No conversations yet.\nTap the pencil button to start chatting.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.only(bottom: 90),
          itemCount: list.length,
          separatorBuilder: (c, i) =>
              Divider(height: 1, indent: 84, color: AppColors.divider),
          itemBuilder: (c, i) => ChatTile(chat: list[i]),
        );
      },
    );
  }

  Widget _callsList() => StreamBuilder<List<CallLog>>(
        stream: _calls,
        builder: (c, s) {
          if (!s.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final list = s.data!;
          if (list.isEmpty) {
            return const SectionEmpty(
                icon: Icons.call_outlined,
                text: 'No calls yet.\nOpen a chat and tap the call or video icon.');
          }
          return ListView.separated(
            padding: const EdgeInsets.only(bottom: 90),
            itemCount: list.length,
            separatorBuilder: (c, i) =>
                Divider(height: 1, indent: 84, color: AppColors.divider),
            itemBuilder: (c, i) => _CallTile(log: list[i]),
          );
        },
      );
}

class ChatTile extends StatelessWidget {
  final ChatSummary chat;
  final bool archived;
  const ChatTile({super.key, required this.chat, this.archived = false});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    if (chat.isGroup) {
      return _tile(context, chat.groupName, '', false, true);
    }
    return UserBuilder(
      uid: chat.peerId ?? '',
      builder: (c, u) => _tile(
          context,
          Db.nicknameFor(chat.chatId, chat.peerId ?? '') ?? u?.name ?? '...',
          u?.photoUrl ?? '',
          u != null && u.showOnline && u.online, false),
    );
  }

  Widget _tile(BuildContext context, String name, String photo, bool online,
      bool group) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      // Tap the profile picture for Pin / Archive / Mute / Delete ...
      leading: GestureDetector(
        onTap: () => showChatMenu(context, chat, archived: archived),
        child: UserAvatar(
            photoUrl: photo,
            name: name,
            radius: 28,
            showOnline: online,
            isGroup: group),
      ),
      title: Text(name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16.5)),
      subtitle: Text.rich(
        TextSpan(children: [
          if (archived && chat.trashed)
            const TextSpan(
                text: 'Deleted · ',
                style: TextStyle(
                    color: AppColors.danger, fontWeight: FontWeight.w700)),
          TextSpan(text: chat.lastMessage),
        ]),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
            color: chat.unread > 0 ? AppColors.text : AppColors.muted,
            fontWeight: chat.unread > 0 ? FontWeight.w600 : FontWeight.normal),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (chat.pinned)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Icon(Icons.push_pin, size: 14, color: AppColors.muted),
                ),
              if (chat.muted)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Icon(Icons.notifications_off,
                      size: 14, color: AppColors.muted),
                ),
              Text(listTime(chat.lastTime),
                  style: TextStyle(fontSize: 12, color: AppColors.muted)),
            ],
          ),
          const SizedBox(height: 6),
          if (chat.unread > 0)
            Container(
              constraints: const BoxConstraints(minWidth: 22),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                  color: AppColors.blue, borderRadius: BorderRadius.circular(12)),
              child: Text('${chat.unread}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold)),
            )
          else
            const SizedBox(height: 20),
        ],
      ),
      onTap: () => openChatFromSummary(context, chat),
      onLongPress: () => showChatMenu(context, chat, archived: archived),
    );
  }
}

class _CallTile extends StatelessWidget {
  final CallLog log;
  const _CallTile({required this.log});

  Widget _row(BuildContext context,
      {required String name,
      required String photo,
      required bool isGroup,
      VoidCallback? onCall}) {
    final bad = log.status != 'answered';
    final color = (!log.outgoing && bad) ? AppColors.danger : AppColors.muted;
    final dirIcon = log.outgoing ? Icons.call_made : Icons.call_received;
    final detail = log.status == 'answered'
        ? (log.duration > 0 ? formatDuration(log.duration) : 'Answered')
        : (log.status == 'declined' ? 'Declined' : 'Missed');
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: UserAvatar(
          photoUrl: photo, name: name, radius: 26, isGroup: isGroup),
      title: Text(name,
          style: TextStyle(
              fontWeight: FontWeight.w700,
              color: (!log.outgoing && bad) ? AppColors.danger : AppColors.text)),
      subtitle: Row(
        children: [
          Icon(dirIcon, size: 14, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text('${listTime(log.time)} • $detail',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: AppColors.muted)),
          ),
        ],
      ),
      trailing: IconButton(
        icon: Icon(log.video ? Icons.videocam : Icons.call, color: AppColors.blue),
        onPressed: onCall,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    if (log.peerId.startsWith('group:')) {
      final chatId = log.peerId.substring(6);
      final gname = Db.groupNameOf(chatId);
      return _row(context,
          name: gname,
          photo: '',
          isGroup: true,
          onCall: () => startGroupCall(context,
              chatId: chatId, groupName: gname, video: log.video));
    }
    return UserBuilder(
      uid: log.peerId,
      builder: (c, u) => _row(context,
          name: u?.name ?? '...',
          photo: u?.photoUrl ?? '',
          isGroup: false,
          onCall: u == null ? null : () => startCall(context, u, video: log.video)),
    );
  }
}
