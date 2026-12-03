import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/models.dart';
import '../services/db_service.dart';
import '../widgets/common.dart';

/// Set a nickname for each person in a chat (only you see it, on this device).
class NicknamesScreen extends StatefulWidget {
  final String chatId;
  final bool isGroup;
  final String? peerId;
  const NicknamesScreen(
      {super.key, required this.chatId, required this.isGroup, this.peerId});

  @override
  State<NicknamesScreen> createState() => _NicknamesScreenState();
}

class _NicknamesScreenState extends State<NicknamesScreen> {
  late final Stream<Map<String, String>> _nicks =
      Db.nicknamesStream(widget.chatId);
  List<String> _people = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final List<String> ids;
    if (widget.isGroup) {
      ids = await Db.groupMembers(widget.chatId);
    } else {
      ids = [Db.me, if ((widget.peerId ?? '').isNotEmpty) widget.peerId!];
    }
    if (mounted) setState(() => _people = ids);
  }

  Future<void> _edit(String uid, String current, String realName) async {
    final c = TextEditingController(text: current);
    final res = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text('Nickname for $realName'),
        content: TextField(
          controller: c,
          autofocus: true,
          maxLength: 30,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Nickname'),
          onSubmitted: (v) => Navigator.pop(d, v),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
          if (current.isNotEmpty)
            TextButton(
                onPressed: () => Navigator.pop(d, ''),
                child: const Text('Remove')),
          TextButton(
              onPressed: () => Navigator.pop(d, c.text),
              child: const Text('Save')),
        ],
      ),
    );
    if (res == null) return;
    try {
      await Db.setNickname(widget.chatId, uid, res);
    } catch (e) {
      if (mounted) showToast(context, 'Could not save the nickname: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Nicknames',
            style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: StreamBuilder<Map<String, String>>(
        stream: _nicks,
        initialData: const {},
        builder: (c, s) {
          final nicks = s.data ?? const <String, String>{};
          return ListView(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
                child: Text(
                    'Give people a nickname in this chat. Only you can see it.',
                    style: TextStyle(color: AppColors.muted)),
              ),
              for (final id in _people)
                UserBuilder(
                  uid: id,
                  builder: (c, u) {
                    final real = id == Db.me ? 'You' : (u?.name ?? '...');
                    final nick = nicks[id] ?? '';
                    return ListTile(
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 20),
                      leading: UserAvatar(
                          photoUrl: u?.photoUrl ?? '',
                          name: u?.name ?? '?',
                          radius: 24),
                      title: Text(nick.isEmpty ? real : nick,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(nick.isEmpty ? 'Set nickname' : real,
                          style: TextStyle(color: AppColors.muted)),
                      trailing: Icon(Icons.edit_outlined, color: AppColors.muted),
                      onTap: () => _edit(id, nick, real),
                    );
                  },
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Search the words in one conversation.
class ChatSearchScreen extends StatefulWidget {
  final String chatId;
  const ChatSearchScreen({super.key, required this.chatId});

  @override
  State<ChatSearchScreen> createState() => _ChatSearchScreenState();
}

class _ChatSearchScreenState extends State<ChatSearchScreen> {
  late final Stream<List<Message>> _msgs = Db.messages(widget.chatId);
  final _q = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  bool _match(Message m) {
    if (m.type == 'system') return false;
    final q = _query.toLowerCase();
    return m.text.toLowerCase().contains(q) ||
        m.fileName.toLowerCase().contains(q);
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _q,
          autofocus: true,
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(
              hintText: 'Search in conversation', border: InputBorder.none),
          onChanged: (v) => setState(() => _query = v.trim()),
        ),
        actions: [
          if (_query.isNotEmpty)
            IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  _q.clear();
                  setState(() => _query = '');
                }),
        ],
      ),
      body: _query.isEmpty
          ? const SectionEmpty(
              icon: Icons.search, text: 'Type a word to search this chat.')
          : StreamBuilder<List<Message>>(
              stream: _msgs,
              builder: (c, s) {
                final hits =
                    (s.data ?? const <Message>[]).where(_match).toList().reversed.toList();
                if (hits.isEmpty) {
                  return const SectionEmpty(
                      icon: Icons.search_off, text: 'No messages found.');
                }
                return ListView.separated(
                  itemCount: hits.length,
                  separatorBuilder: (c, i) =>
                      Divider(height: 1, color: AppColors.divider),
                  itemBuilder: (c, i) {
                    final m = hits[i];
                    final who = m.senderId == Db.me ? 'You' : m.senderName;
                    return ListTile(
                      title: Text(m.text.isNotEmpty ? m.text : m.fileName,
                          maxLines: 2, overflow: TextOverflow.ellipsis),
                      subtitle: Text('$who · ${listTime(m.time)}',
                          style: TextStyle(color: AppColors.muted)),
                    );
                  },
                );
              },
            ),
    );
  }
}
