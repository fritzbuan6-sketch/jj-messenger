import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/db_service.dart';
import '../widgets/common.dart';

class AccountSettingsScreen extends StatefulWidget {
  const AccountSettingsScreen({super.key});

  @override
  State<AccountSettingsScreen> createState() => _AccountSettingsScreenState();
}

class _AccountSettingsScreenState extends State<AccountSettingsScreen> {
  final _name = TextEditingController();
  final _bio = TextEditingController();
  bool _loaded = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    Db.getUser(Db.me).then((u) {
      if (!mounted || u == null) return;
      setState(() {
        _name.text = u.name;
        _bio.text = u.bio;
        _loaded = true;
      });
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.length < 2) {
      showToast(context, 'Please enter your name.');
      return;
    }
    setState(() => _saving = true);
    try {
      await Db.updateUser({'name': name, 'bio': _bio.text.trim()});
      if (mounted) {
        showToast(context, 'Profile updated');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        showToast(context, 'Could not save: $e');
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    return Scaffold(
      appBar: AppBar(title: const Text('Account Settings')),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                TextField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    decoration: inputDeco('Name', Icons.person_outline)),
                const SizedBox(height: 14),
                TextField(
                    controller: _bio,
                    maxLength: 80,
                    decoration: inputDeco('Bio / status', Icons.edit_note)),
                const SizedBox(height: 6),
                TextField(
                  enabled: false,
                  controller: TextEditingController(
                      text: Db.userNow(Db.me)?.email ?? ''),
                  decoration: inputDeco('Email', Icons.email_outlined),
                ),
                const SizedBox(height: 24),
                GradientButton(
                    label: 'Save Changes', loading: _saving, onPressed: _save),
              ],
            ),
    );
  }
}

class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: StreamBuilder<AppUser?>(
        stream: Db.userStream(Db.me),
        builder: (c, s) {
          final u = s.data;
          if (u == null) return const Center(child: CircularProgressIndicator());
          return ListView(
            children: [
              SwitchListTile(
                title: const Text('Message and call notifications'),
                subtitle: const Text(
                    'Receive push notifications for new messages and incoming calls'),
                value: u.notificationsEnabled,
                onChanged: (v) => Db.updateUser({'notificationsEnabled': v}),
              ),
            ],
          );
        },
      ),
    );
  }
}

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  static const _faq = [
    ['How do I start a chat?',
        'Tap the pencil button on the Home screen, or open Discover and tap a user.'],
    ['How do I send a voice message?',
        'Press and hold the microphone button in a chat, then release to send.'],
    ['How do I make a call?',
        'Open a one-to-one chat and tap the phone or camera icon at the top.'],
    ['How do I create a group?',
        'Tap the pencil button (or "New group" in Discover), name the group and choose members.'],
    ['How do I hide my online status?',
        'Go to Profile > Privacy & Security and turn off "Show online status".'],
    ['I am not getting notifications.',
        'Check Profile > Notifications and make sure notifications are allowed for J&J Messenger in your phone settings.'],
  ];

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    return Scaffold(
      appBar: AppBar(title: const Text('Help & Support')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          for (final f in _faq)
            Card(
              elevation: 0,
              color: AppColors.field,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: ExpansionTile(
                shape: const Border(),
                collapsedShape: const Border(),
                title: Text(f[0], style: const TextStyle(fontWeight: FontWeight.w700)),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [Text(f[1])],
              ),
            ),
        ],
      ),
    );
  }
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    return Scaffold(
      appBar: AppBar(title: const Text('About J&J Messenger')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const JJLogo(size: 110),
              const SizedBox(height: 22),
              const Text('J&J Messenger',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text('Version 1.0.0', style: TextStyle(color: AppColors.muted)),
              const SizedBox(height: 16),
              const Text('Chat • Connect • Stay Close',
                  style: TextStyle(
                      fontStyle: FontStyle.italic,
                      fontSize: 16,
                      color: AppColors.blue)),
              const SizedBox(height: 16),
              Text(
                'Fast chat, voice and video calls, group chats, stickers and more. Always together with J&J!',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
