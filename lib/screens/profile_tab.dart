import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/actions.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/db_service.dart';
import '../widgets/common.dart';
import 'edit_profile_screen.dart';
import 'profile_view_screen.dart';
import 'qr_screens.dart';
import 'settings_screens.dart';
import 'privacy_screen.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  late final Stream<AppUser?> _me = Db.userStream(Db.me);
  bool _uploading = false;

  Future<void> _changePhoto() async {
    final x = await ImagePicker()
        .pickImage(source: ImageSource.gallery, imageQuality: 80, maxWidth: 512);
    if (x == null) return;
    setState(() => _uploading = true);
    try {
      await Db.setProfilePhoto(await x.readAsBytes());
    } catch (e) {
      if (mounted) showToast(context, 'Could not upload photo: $e');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _chooseTheme() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => SafeArea(
        child: ValueListenableBuilder<ThemeMode>(
          valueListenable: ThemeController.mode,
          builder: (ctx, current, _) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 16),
              const Text('Appearance',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
              const SizedBox(height: 8),
              _themeTile(ThemeMode.light, 'Light', Icons.light_mode, current),
              _themeTile(ThemeMode.dark, 'Dark', Icons.dark_mode, current),
              _themeTile(ThemeMode.system, 'Use system setting',
                  Icons.phone_android, current),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _themeTile(
          ThemeMode m, String label, IconData icon, ThemeMode current) =>
      ListTile(
        leading: Icon(icon, color: AppColors.blue),
        title: Text(label),
        trailing: current == m
            ? const Icon(Icons.check_circle, color: AppColors.blue)
            : null,
        onTap: () => ThemeController.set(m),
      );

  void _go(Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Profile',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 22)),
      ),
      body: StreamBuilder<AppUser?>(
        stream: _me,
        builder: (c, s) {
          final u = s.data;
          if (u == null) return const Center(child: CircularProgressIndicator());
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              const SizedBox(height: 12),
              Center(
                child: Stack(
                  children: [
                    UserAvatar(photoUrl: u.photoUrl, name: u.name, radius: 56),
                    if (_uploading)
                      const Positioned.fill(
                          child: CircularProgressIndicator(strokeWidth: 3)),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: InkWell(
                        onTap: _uploading ? null : _changePhoto,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                              color: AppColors.blue,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.surface, width: 2)),
                          child: const Icon(Icons.camera_alt,
                              color: Colors.white, size: 18),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Center(
                child: Text(u.name,
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w800)),
              ),
              if (u.username.isNotEmpty)
                Center(
                  child: Text('@${u.username}',
                      style: TextStyle(
                          color: AppColors.blue, fontWeight: FontWeight.w700)),
                ),
              Center(
                child: Text(u.email,
                    style: TextStyle(color: AppColors.muted)),
              ),
              if (u.bio.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Center(
                      child: Text(u.bio, textAlign: TextAlign.center)),
                ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _go(ProfileViewScreen(uid: u.uid)),
                      icon: const Icon(Icons.person_outline),
                      label: const Text('View Profile'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _go(const EditProfileScreen()),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit Profile'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Divider(),
              _item(Icons.qr_code_2, 'My QR Code', () => _go(const MyQrScreen())),
              _item(Icons.qr_code_scanner, 'Scan QR Code',
                  () => _go(const ScanQrScreen())),
              _item(Icons.dark_mode_outlined, 'Appearance', _chooseTheme),
              _item(Icons.settings, 'Account Settings',
                  () => _go(const AccountSettingsScreen())),
              _item(Icons.notifications_none, 'Notifications',
                  () => _go(const NotificationSettingsScreen())),
              _item(Icons.lock_outline, 'Privacy & Security',
                  () => _go(const PrivacyScreen())),
              _item(Icons.help_outline, 'Help & Support',
                  () => _go(const HelpScreen())),
              _item(Icons.info_outline, 'About J&J Messenger',
                  () => _go(const AboutScreen())),
              const SizedBox(height: 22),
              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.dangerBg,
                    foregroundColor: AppColors.danger,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () => confirmLogout(context),
                  icon: const Icon(Icons.logout),
                  label: const Text('Log Out',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _item(IconData icon, String label, VoidCallback onTap) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon, color: AppColors.blue),
        title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        trailing: Icon(Icons.chevron_right, color: AppColors.muted),
        onTap: onTap,
      );
}
