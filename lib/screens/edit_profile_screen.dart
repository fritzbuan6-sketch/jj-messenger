import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/profile_fields.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/db_service.dart';
import '../widgets/common.dart';

/// Edit your profile: photo, name, username, bio, phone, birthday, gender, city.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _username;
  late final TextEditingController _bio;
  late final TextEditingController _phone;
  late final TextEditingController _city;
  late final TextEditingController _birthdayText;
  String _birthday = '';
  String? _gender;
  String? _province;
  bool _saving = false;
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    final u = Db.userNow(Db.me);
    _name = TextEditingController(text: u?.name ?? '');
    _username = TextEditingController(text: u?.username ?? '');
    _bio = TextEditingController(text: u?.bio ?? '');
    _phone = TextEditingController(text: u?.phone ?? '');
    _city = TextEditingController(text: u?.city ?? '');
    _birthday = u?.birthday ?? '';
    _birthdayText = TextEditingController(text: birthdayLabel(_birthday));
    _gender = kGenders.contains(u?.gender) ? u!.gender : null;
    _province = kProvinces.contains(u?.province) ? u!.province : null;
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _bio.dispose();
    _phone.dispose();
    _city.dispose();
    _birthdayText.dispose();
    super.dispose();
  }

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

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    final un = _username.text.trim().toLowerCase().replaceAll('@', '');
    if (await Db.usernameTaken(un, exceptUid: Db.me)) {
      if (!mounted) return;
      showToast(context, 'This username is already taken.');
      return;
    }
    if (_birthday.isNotEmpty && (ageFromBirthday(_birthday) ?? 99) < 13) {
      showToast(context, 'You must be at least 13 years old.');
      return;
    }
    setState(() => _saving = true);
    try {
      await Db.updateUser({
        'name': _name.text.trim(),
        'username': un,
        'bio': _bio.text.trim(),
        'phone': _phone.text.replaceAll(RegExp(r'[\s\-]'), ''),
        'birthday': _birthday,
        'gender': _gender ?? '',
        'city': _city.text.trim(),
        'province': _province ?? '',
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showToast(context, e is AuthException ? e.message : 'Could not save: $e');
      return;
    }
    if (!mounted) return;
    showToast(context, 'Profile saved.');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Edit Profile',
            style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: const Text('Save',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          ),
        ],
      ),
      body: StreamBuilder<AppUser?>(
        stream: Db.userStream(Db.me),
        builder: (c, s) {
          final u = s.data;
          return Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              children: [
                Center(
                  child: Stack(
                    children: [
                      UserAvatar(
                          photoUrl: u?.photoUrl ?? '',
                          name: _name.text,
                          radius: 54),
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
                                border: Border.all(
                                    color: AppColors.surface, width: 2)),
                            child: const Icon(Icons.camera_alt,
                                color: Colors.white, size: 18),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: inputDeco('Full name', Icons.person_outline),
                  validator: (v) => (v == null || v.trim().length < 2)
                      ? 'Enter your name'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _username,
                  autocorrect: false,
                  decoration: inputDeco('Username', Icons.alternate_email),
                  validator: (v) => validateUsername(v),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _bio,
                  maxLength: 80,
                  decoration: inputDeco('Bio', Icons.info_outline),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: inputDeco('Phone number', Icons.phone_outlined),
                  validator: validatePhone,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _birthdayText,
                  readOnly: true,
                  decoration: inputDeco('Birthday', Icons.cake_outlined),
                  onTap: () async {
                    final d = await pickBirthday(context, _birthday);
                    if (d == null) return;
                    setState(() {
                      _birthday = d;
                      _birthdayText.text = birthdayLabel(d);
                    });
                  },
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: _gender,
                  decoration: inputDeco('Gender', Icons.wc_outlined),
                  items: [
                    for (final g in kGenders)
                      DropdownMenuItem(value: g, child: Text(g)),
                  ],
                  onChanged: (v) => setState(() => _gender = v),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: _province,
                  isExpanded: true,
                  menuMaxHeight: 320,
                  decoration: inputDeco('Province', Icons.map_outlined),
                  items: [
                    for (final pv in kProvinces)
                      DropdownMenuItem(value: pv, child: Text(pv)),
                  ],
                  onChanged: (v) => setState(() => _province = v),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _city,
                  textCapitalization: TextCapitalization.words,
                  decoration:
                      inputDeco('City', Icons.location_city_outlined),
                ),
                const SizedBox(height: 22),
                GradientButton(
                    label: 'Save changes', loading: _saving, onPressed: _save),
              ],
            ),
          );
        },
      ),
    );
  }
}
