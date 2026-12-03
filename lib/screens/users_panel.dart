import 'package:flutter/material.dart';
import '../core/actions.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/models.dart';
import '../services/db_service.dart';
import '../widgets/common.dart';

/// Searchable list of all registered users. Used by Discover and Search screens.
class UsersPanel extends StatefulWidget {
  final bool autofocus;
  final bool showOnlineRow;
  const UsersPanel({super.key, this.autofocus = false, this.showOnlineRow = false});

  @override
  State<UsersPanel> createState() => _UsersPanelState();
}

class _UsersPanelState extends State<UsersPanel> {
  final _search = TextEditingController();
  late final Stream<List<AppUser>> _users = Db.allUsers();
  late final Stream<Set<String>> _contacts = Db.contactIds();
  String _q = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            controller: _search,
            autofocus: widget.autofocus,
            onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
            decoration: InputDecoration(
              hintText: 'Search users by name or email',
              prefixIcon: const Icon(Icons.search, color: AppColors.blue),
              suffixIcon: _q.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _search.clear();
                        setState(() => _q = '');
                      }),
              filled: true,
              fillColor: AppColors.field,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
          ),
        ),
        Expanded(
          child: StreamBuilder<List<AppUser>>(
            stream: _users,
            builder: (c, us) {
              if (!us.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              return StreamBuilder<Set<String>>(
                stream: _contacts,
                builder: (c, cs) {
                  final contacts = cs.data ?? <String>{};
                  final all = us.data!;
                  final list = _q.isEmpty
                      ? all
                      : all
                          .where((u) =>
                              u.name.toLowerCase().contains(_q) ||
                              u.email.toLowerCase().contains(_q))
                          .toList();
                  final online = all.where((u) => u.showOnline && u.online).toList();

                  return ListView(
                    padding: const EdgeInsets.only(bottom: 24),
                    children: [
                      if (widget.showOnlineRow && _q.isEmpty && online.isNotEmpty) ...[
                        const Padding(
                          padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
                          child: Text('Online now',
                              style: TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 16)),
                        ),
                        SizedBox(
                          height: 92,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            itemCount: online.length,
                            itemBuilder: (c, i) => InkWell(
                              onTap: () => openChatWithUser(context, online[i]),
                              child: Container(
                                width: 72,
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: Column(
                                  children: [
                                    UserAvatar(
                                        photoUrl: online[i].photoUrl,
                                        name: online[i].name,
                                        radius: 27,
                                        showOnline: true),
                                    const SizedBox(height: 6),
                                    Text(online[i].name.split(' ').first,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 12)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: Text(
                            _q.isEmpty ? 'People on J&J' : 'Search results',
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 16)),
                      ),
                      if (list.isEmpty)
                        Padding(
                          padding: EdgeInsets.all(32),
                          child: Center(
                              child: Text('No users found.',
                                  style: TextStyle(color: AppColors.muted))),
                        ),
                      for (final u in list)
                        _userTile(context, u, contacts.contains(u.uid)),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _userTile(BuildContext context, AppUser u, bool isContact) {
    return ListTile(
      leading: UserAvatar(
          photoUrl: u.photoUrl,
          name: u.name,
          radius: 24,
          showOnline: u.showOnline && u.online),
      title: Text(u.name, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(
          u.bio.isNotEmpty ? u.bio : presenceText(u),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: AppColors.muted)),
      onTap: () => openChatWithUser(context, u),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: isContact ? 'Remove contact' : 'Add contact',
            icon: Icon(isContact ? Icons.person_remove : Icons.person_add_alt_1,
                color: isContact ? AppColors.muted : AppColors.blue),
            onPressed: () async {
              if (isContact) {
                await Db.removeContact(u.uid);
              } else {
                await Db.addContact(u.uid);
              }
              if (context.mounted) {
                showToast(context,
                    isContact ? '${u.name} removed from contacts' : '${u.name} added to contacts');
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.chat_bubble_outline, color: AppColors.blue),
            onPressed: () => openChatWithUser(context, u),
          ),
        ],
      ),
    );
  }
}
