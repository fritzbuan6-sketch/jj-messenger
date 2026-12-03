import 'package:flutter/material.dart';
import '../core/actions.dart';
import '../core/profile_fields.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/models.dart';
import '../services/db_service.dart';
import '../widgets/common.dart';
import 'edit_profile_screen.dart';
import 'qr_screens.dart';

/// Profile of any user. Your own profile shows everything and an Edit button.
/// Other people's profiles hide their email, phone number and birthday.
class ProfileViewScreen extends StatelessWidget {
  final String uid;
  const ProfileViewScreen({super.key, required this.uid});

  bool get _isMe => uid == Db.me;

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Profile',
            style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          if (_isMe)
            IconButton(
              tooltip: 'Edit profile',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const EditProfileScreen())),
            ),
        ],
      ),
      body: StreamBuilder<AppUser?>(
        stream: Db.userStream(uid),
        builder: (c, s) {
          final u = s.data;
          if (u == null) return const Center(child: CircularProgressIndicator());
          return ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              _header(u),
              const SizedBox(height: 62),
              Center(
                child: Text(u.name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.w900)),
              ),
              if (u.username.isNotEmpty)
                Center(
                  child: Text('@${u.username}',
                      style: TextStyle(
                          color: AppColors.blue, fontWeight: FontWeight.w700)),
                ),
              const SizedBox(height: 4),
              Center(
                child: Text(_isMe ? 'Online' : presenceText(u),
                    style: TextStyle(color: AppColors.muted)),
              ),
              if (u.bio.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(28, 10, 28, 0),
                  child: Text(u.bio, textAlign: TextAlign.center),
                ),
              const SizedBox(height: 18),
              _actions(context, u),
              const SizedBox(height: 18),
              _details(u),
            ],
          );
        },
      ),
    );
  }

  Widget _header(AppUser u) => Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
              height: 150,
              decoration: const BoxDecoration(gradient: AppColors.backdrop)),
          Positioned(
            bottom: -54,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                  color: AppColors.surface, shape: BoxShape.circle),
              child:
                  UserAvatar(photoUrl: u.photoUrl, name: u.name, radius: 52),
            ),
          ),
        ],
      );

  Widget _actions(BuildContext context, AppUser u) {
    if (_isMe) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const EditProfileScreen())),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit Profile'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const MyQrScreen())),
                icon: const Icon(Icons.qr_code_2),
                label: const Text('My QR Code'),
              ),
            ),
          ],
        ),
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _round(Icons.chat_bubble_outline, 'Message',
            () => openChatWithUser(context, u)),
        const SizedBox(width: 28),
        _round(Icons.call_outlined, 'Voice',
            () => startCall(context, u, video: false)),
        const SizedBox(width: 28),
        _round(Icons.videocam_outlined, 'Video',
            () => startCall(context, u, video: true)),
      ],
    );
  }

  Widget _round(IconData icon, String label, VoidCallback onTap) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(30),
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                  color: AppColors.field, shape: BoxShape.circle),
              child: Icon(icon, color: AppColors.blue),
            ),
          ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontSize: 12.5)),
        ],
      );

  Widget _details(AppUser u) {
    final age = ageFromBirthday(u.birthday);
    final rows = <Widget>[
      if (u.username.isNotEmpty)
        _row(Icons.alternate_email, 'Username', '@${u.username}'),
      if (_isMe && u.email.isNotEmpty) _row(Icons.email_outlined, 'Email', u.email),
      if (_isMe && u.phone.isNotEmpty) _row(Icons.phone_outlined, 'Phone', u.phone),
      if (_isMe && u.birthday.isNotEmpty)
        _row(Icons.cake_outlined, 'Birthday',
            '${birthdayLabel(u.birthday)}${age == null ? '' : '  ·  $age years old'}'),
      if (u.gender.isNotEmpty) _row(Icons.wc_outlined, 'Gender', u.gender),
      if (u.province.isNotEmpty)
        _row(Icons.map_outlined, 'Province', u.province),
      if (u.city.isNotEmpty)
        _row(Icons.location_city_outlined, 'City', u.city),
    ];
    if (rows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Text(
            _isMe
                ? 'Tap Edit Profile to add your details.'
                : 'This person has not added more details yet.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted)),
      );
    }
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
          color: AppColors.field, borderRadius: BorderRadius.circular(18)),
      child: Column(children: rows),
    );
  }

  Widget _row(IconData icon, String label, String value) => ListTile(
        leading: Icon(icon, color: AppColors.blue),
        title: Text(label, style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
        subtitle: Text(value,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
      );
}
