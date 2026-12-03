import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/db_service.dart';
import '../widgets/common.dart';
import 'chat_screen.dart';

class CreateGroupScreen extends StatefulWidget {
  final List<String> initialMembers;
  const CreateGroupScreen({super.key, this.initialMembers = const []});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final _name = TextEditingController();
  late final Stream<List<AppUser>> _users = Db.allUsers();
  final Set<String> _selected = {};
  bool _creating = false;

  @override
  void initState() {
    super.initState();
    _selected.addAll(widget.initialMembers);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _name.text.trim();
    setState(() => _creating = true);
    try {
      final id = await Db.createGroup(name, _selected.toList());
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(chatId: id, isGroup: true, groupName: name),
        ),
      );
    } catch (e) {
      if (mounted) {
        showToast(context, 'Could not create group: $e');
        setState(() => _creating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    final canCreate = _name.text.trim().isNotEmpty && _selected.isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: const Text('New group')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _name,
              onChanged: (_) => setState(() {}),
              textCapitalization: TextCapitalization.words,
              decoration: inputDeco('Group name', Icons.groups),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Add members (${_selected.length} selected)',
                  style: TextStyle(
                      fontWeight: FontWeight.w700, color: AppColors.muted)),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<AppUser>>(
              stream: _users,
              builder: (c, s) {
                if (!s.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final list = s.data!;
                if (list.isEmpty) {
                  return const SectionEmpty(
                      icon: Icons.people_outline,
                      text: 'No other users yet.\nInvite friends to join J&J.');
                }
                return ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (c, i) {
                    final u = list[i];
                    final sel = _selected.contains(u.uid);
                    return CheckboxListTile(
                      value: sel,
                      activeColor: AppColors.blue,
                      onChanged: (v) => setState(() {
                        if (v == true) {
                          _selected.add(u.uid);
                        } else {
                          _selected.remove(u.uid);
                        }
                      }),
                      secondary: UserAvatar(
                          photoUrl: u.photoUrl, name: u.name, radius: 22),
                      title: Text(u.name),
                      subtitle: Text(u.email),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: GradientButton(
                label: 'Create Group',
                icon: Icons.check,
                loading: _creating,
                onPressed: canCreate ? _create : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
