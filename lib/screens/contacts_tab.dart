import 'package:flutter/material.dart';
import '../core/actions.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/models.dart';
import '../services/db_service.dart';
import '../widgets/common.dart';
import 'qr_screens.dart';
import 'search_users_screen.dart';

class ContactsTab extends StatefulWidget {
  const ContactsTab({super.key});

  @override
  State<ContactsTab> createState() => _ContactsTabState();
}

class _ContactsTabState extends State<ContactsTab> {
  late final Stream<List<AppUser>> _users = Db.allUsers();
  late final Stream<Set<String>> _contacts = Db.contactIds();

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Contacts',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 22)),
        actions: [
          IconButton(
            tooltip: 'Scan QR code',
            icon: const Icon(Icons.qr_code_scanner, color: AppColors.blue),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ScanQrScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.person_add_alt_1, color: AppColors.blue),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const SearchUsersScreen())),
          ),
        ],
      ),
      body: StreamBuilder<List<AppUser>>(
        stream: _users,
        builder: (c, us) => StreamBuilder<Set<String>>(
          stream: _contacts,
          builder: (c, cs) {
            if (!us.hasData || !cs.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final ids = cs.data!;
            final list = us.data!.where((u) => ids.contains(u.uid)).toList();
            if (list.isEmpty) {
              return const SectionEmpty(
                  icon: Icons.people_outline,
                  text: 'No contacts yet.\nTap the add icon to find people.');
            }
            return ListView.separated(
              itemCount: list.length,
              separatorBuilder: (c, i) =>
                  Divider(height: 1, indent: 80, color: AppColors.divider),
              itemBuilder: (c, i) {
                final u = list[i];
                return ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  leading: UserAvatar(
                      photoUrl: u.photoUrl,
                      name: u.name,
                      radius: 26,
                      showOnline: u.showOnline && u.online),
                  title: Text(u.name,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(presenceText(u),
                      style: TextStyle(
                          color: (u.showOnline && u.online)
                              ? AppColors.online
                              : AppColors.muted)),
                  onTap: () => openChatWithUser(context, u),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.call, color: AppColors.blue),
                        onPressed: () => startCall(context, u, video: false),
                      ),
                      IconButton(
                        icon: const Icon(Icons.videocam, color: AppColors.blue),
                        onPressed: () => startCall(context, u, video: true),
                      ),
                    ],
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
