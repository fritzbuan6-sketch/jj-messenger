import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/auth_service.dart';
import '../services/db_service.dart';
import '../widgets/common.dart';

class PrivacyScreen extends StatefulWidget {
  const PrivacyScreen({super.key});

  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends State<PrivacyScreen> {
  late final Stream<AppUser?> _me = Db.userStream(Db.me);

  Future<void> _changePassword() async {
    final cur = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Change password'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: cur,
                  obscureText: true,
                  decoration: inputDeco('Current password', Icons.lock_outline)),
              const SizedBox(height: 10),
              TextField(
                  controller: next,
                  obscureText: true,
                  decoration: inputDeco('New password', Icons.lock_reset)),
              const SizedBox(height: 10),
              TextField(
                  controller: confirm,
                  obscureText: true,
                  decoration:
                      inputDeco('Confirm new password', Icons.lock_reset)),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(d, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(d, true),
              child: const Text('Save')),
        ],
      ),
    );
    final current = cur.text;
    final newPass = next.text;
    final again = confirm.text;
    cur.dispose();
    next.dispose();
    confirm.dispose();
    if (ok != true || !mounted) return;
    if (newPass.length < 6) {
      showToast(context, 'The new password must be at least 6 characters.');
      return;
    }
    if (newPass != again) {
      showToast(context, 'The new passwords do not match.');
      return;
    }
    try {
      await AuthService.changePassword(current, newPass);
      if (mounted) showToast(context, 'Password changed.');
    } catch (e) {
      if (mounted) showToast(context, AuthService.friendlyError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy & Security')),
      body: StreamBuilder<AppUser?>(
        stream: _me,
        builder: (c, s) {
          final u = s.data;
          if (u == null) return const Center(child: CircularProgressIndicator());
          return ListView(
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Text('Visibility',
                    style: TextStyle(
                        fontWeight: FontWeight.w800, color: AppColors.blue)),
              ),
              SwitchListTile(
                title: const Text('Show online status'),
                subtitle: const Text('Let others see when you are online'),
                value: u.showOnline,
                onChanged: (v) => Db.updateUser({'showOnline': v}),
              ),
              SwitchListTile(
                title: const Text('Show last seen'),
                subtitle: const Text('Let others see when you were last active'),
                value: u.showLastSeen,
                onChanged: (v) => Db.updateUser({'showLastSeen': v}),
              ),
              SwitchListTile(
                title: const Text('Read receipts'),
                subtitle: const Text('Send read receipts in one-to-one chats'),
                value: u.readReceipts,
                onChanged: (v) => Db.updateUser({'readReceipts': v}),
              ),
              const Divider(),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Text('Security',
                    style: TextStyle(
                        fontWeight: FontWeight.w800, color: AppColors.blue)),
              ),
              ListTile(
                leading: const Icon(Icons.password, color: AppColors.blue),
                title: const Text('Change password'),
                subtitle: const Text('Update your account password'),
                onTap: _changePassword,
              ),
              ListTile(
                leading: const Icon(Icons.verified_user, color: AppColors.blue),
                title: const Text('Account protection'),
                subtitle: const Text(
                    'Your account is protected by your password.'),
              ),
            ],
          );
        },
      ),
    );
  }
}
