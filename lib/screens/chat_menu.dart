import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/db_service.dart';
import '../widgets/common.dart';
import 'profile_view_screen.dart';

/// Menu for a chat in the list (tap the profile picture or long-press the chat):
/// Pin, Archive, Mute, Add members, Mark as unread, Leave group, Delete.
/// Delete does NOT remove the chat: it moves it to Archive, and only deleting
/// it again inside Archive removes it for good.
Future<void> showChatMenu(BuildContext context, ChatSummary chat,
    {bool archived = false}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (c) =>
        _ChatMenu(chat: chat, archived: archived, parentContext: context),
  );
}

class _ChatMenu extends StatelessWidget {
  final ChatSummary chat;
  final bool archived;
  final BuildContext parentContext;
  const _ChatMenu(
      {required this.chat, required this.archived, required this.parentContext});

  bool get _muted => Db.prefsNow(chat.chatId).muted;

  Future<bool> _confirm(String title, String body, String yes) async {
    final ok = await showDialog<bool>(
      context: parentContext,
      builder: (d) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(d, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(d, true),
              child: Text(yes,
                  style: const TextStyle(color: AppColors.danger))),
        ],
      ),
    );
    return ok == true;
  }

  void _toast(String msg) {
    if (parentContext.mounted) showToast(parentContext, msg);
  }

  Widget _item(BuildContext c, IconData icon, String label, VoidCallback onTap,
          {Color? color}) =>
      ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 24),
        leading: Icon(icon, size: 26, color: color ?? AppColors.text),
        title: Text(label,
            style: TextStyle(
                fontSize: 17, color: color ?? AppColors.text)),
        onTap: () {
          Navigator.pop(c);
          onTap();
        },
      );

  Widget _header(BuildContext c) {
    Widget body(String photo, String name) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
          child: Row(
            children: [
              UserAvatar(
                  photoUrl: photo,
                  name: name,
                  radius: 24,
                  isGroup: chat.isGroup),
              const SizedBox(width: 14),
              Expanded(
                child: Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800)),
              ),
              if (!chat.isGroup && chat.peerId != null)
                TextButton(
                  onPressed: () {
                    Navigator.pop(c);
                    Navigator.push(
                        parentContext,
                        MaterialPageRoute(
                            builder: (_) =>
                                ProfileViewScreen(uid: chat.peerId!)));
                  },
                  child: const Text('View profile'),
                ),
            ],
          ),
        );
    if (chat.isGroup) return body('', chat.groupName);
    return UserBuilder(
      uid: chat.peerId ?? '',
      builder: (c, u) => body(u?.photoUrl ?? '', u?.name ?? ''),
    );
  }

  @override
  Widget build(BuildContext context) {
    final id = chat.chatId;
    final items = <Widget>[];
    if (archived) {
      items.addAll([
        _item(context, Icons.unarchive_outlined, 'Restore to chats', () async {
          await Db.restoreChat(id);
          _toast('Chat restored');
        }),
        _item(context, Icons.delete_forever, 'Delete permanently', () async {
          final ok = await _confirm('Delete for good?',
              'All messages in this chat will be removed. This cannot be undone.',
              'Delete');
          if (!ok) return;
          await Db.deleteChat(id);
          _toast('Chat deleted');
        }, color: AppColors.danger),
      ]);
    } else {
      items.addAll([
        _item(context, Icons.push_pin,
            chat.pinned ? 'Unpin' : 'Pin', () => Db.togglePinChat(id)),
        _item(context, Icons.archive, 'Archive', () async {
          await Db.archiveChat(id);
          _toast('Chat archived');
        }),
        _item(context, _muted ? Icons.notifications_active : Icons.notifications,
            _muted ? 'Unmute' : 'Mute', () async {
          final now = !_muted;
          await Db.updatePrefs(id, (p) => p.copyWith(muted: now));
          _toast(now ? 'Notifications muted' : 'Notifications on');
        }),
        if (chat.isGroup)
          _item(context, Icons.person_add_alt_1, 'Add members',
              () => showAddMembersSheet(parentContext, id)),
        _item(
          context,
          chat.unread > 0 ? Icons.mark_email_read : Icons.mark_email_unread,
          chat.unread > 0 ? 'Mark as read' : 'Mark as unread',
          () => chat.unread > 0 ? Db.clearUnread(id) : Db.markUnread(id),
        ),
        if (chat.isGroup)
          _item(context, Icons.logout, 'Leave group', () async {
            final ok = await _confirm('Leave group?',
                'You will stop getting messages from this group.', 'Leave');
            if (!ok) return;
            await Db.leaveGroup(id);
            _toast('You left the group');
          }, color: AppColors.danger),
        _item(context, Icons.delete, 'Delete', () async {
          final ok = await _confirm('Delete chat?',
              'The chat will be moved to Archive first. To remove it for good, open Archive and delete it there.',
              'Delete');
          if (!ok) return;
          await Db.archiveChat(id, deleted: true);
          _toast('Moved to Archive');
        }, color: AppColors.danger),
      ]);
    }
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(4)),
            ),
            const SizedBox(height: 12),
            _header(context),
            const Divider(height: 8),
            ...items,
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

/// Pick friends to add to a group chat.
Future<void> showAddMembersSheet(BuildContext context, String chatId) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _AddMembersSheet(chatId: chatId),
  );
}

class _AddMembersSheet extends StatefulWidget {
  final String chatId;
  const _AddMembersSheet({required this.chatId});

  @override
  State<_AddMembersSheet> createState() => _AddMembersSheetState();
}

class _AddMembersSheetState extends State<_AddMembersSheet> {
  late final Stream<List<AppUser>> _users = Db.allUsers();
  final Set<String> _picked = {};
  List<String> _existing = [];

  @override
  void initState() {
    super.initState();
    Db.groupMembers(widget.chatId).then((m) {
      if (mounted) setState(() => _existing = m);
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.6,
        child: Column(
          children: [
            const SizedBox(height: 16),
            const Text('Add members',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            Expanded(
              child: StreamBuilder<List<AppUser>>(
                stream: _users,
                builder: (c, s) {
                  final list = (s.data ?? const <AppUser>[])
                      .where((u) => !_existing.contains(u.uid))
                      .toList();
                  if (list.isEmpty) {
                    return const SectionEmpty(
                        icon: Icons.group_outlined,
                        text: 'Everyone is already in this group.');
                  }
                  return ListView(
                    children: [
                      for (final u in list)
                        CheckboxListTile(
                          value: _picked.contains(u.uid),
                          onChanged: (v) => setState(() {
                            if (v == true) {
                              _picked.add(u.uid);
                            } else {
                              _picked.remove(u.uid);
                            }
                          }),
                          secondary: UserAvatar(
                              photoUrl: u.photoUrl, name: u.name, radius: 22),
                          title: Text(u.name),
                        ),
                    ],
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: GradientButton(
                label: _picked.isEmpty ? 'Add' : 'Add (${_picked.length})',
                onPressed: _picked.isEmpty
                    ? null
                    : () async {
                        await Db.addGroupMembers(
                            widget.chatId, _picked.toList());
                        if (!context.mounted) return;
                        Navigator.pop(context);
                        showToast(context, 'Members added');
                      },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
