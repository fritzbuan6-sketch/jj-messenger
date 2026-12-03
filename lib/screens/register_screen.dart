import 'package:flutter/material.dart';
import '../core/profile_fields.dart';
import '../core/theme.dart';
import '../services/auth_service.dart';
import '../services/db_service.dart';
import '../services/email_service.dart';
import '../services/otp_service.dart';
import '../widgets/bubbles_backdrop.dart';
import '../widgets/common.dart';
import 'verify_otp_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _confirm = TextEditingController();
  final _username = TextEditingController();
  final _phone = TextEditingController();
  final _city = TextEditingController();
  final _birthdayText = TextEditingController();
  String _birthday = ''; // yyyy-MM-dd
  String? _gender;
  String? _province;
  bool _loading = false;
  bool _obscure = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    _confirm.dispose();
    _username.dispose();
    _phone.dispose();
    _city.dispose();
    _birthdayText.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_form.currentState!.validate()) return;
    final email = _email.text.trim();
    setState(() => _loading = true);
    final emailUsed = await Db.emailExists(email);
    final nameUsed = !emailUsed && await Db.usernameTaken(_username.text);
    if (!mounted) return;
    setState(() => _loading = false);
    if (emailUsed) {
      showToast(context, 'This email is already registered.');
      return;
    }
    if (nameUsed) {
      showToast(context, 'This username is already taken.');
      return;
    }
    final age = ageFromBirthday(_birthday);
    if (age == null) {
      showToast(context, 'Please select your birthday.');
      return;
    }
    if (age < 13) {
      showToast(context, 'You must be at least 13 years old to join.');
      return;
    }
    setState(() => _loading = true);
    try {
      // Step 1: email a 6-digit code. The account is created in step 2
      // (VerifyOtpScreen), only after the code is entered correctly.
      final code = OtpService.generate(email);
      final sent = await EmailService.sendOtp(
          toEmail: email, toName: _name.text.trim(), code: code);
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => VerifyOtpScreen(
            name: _name.text.trim(),
            email: email,
            password: _pass.text,
            profile: {
              'username':
                  _username.text.trim().toLowerCase().replaceAll('@', ''),
              'phone': _phone.text.replaceAll(RegExp(r'[\s\-]'), ''),
              'birthday': _birthday,
              'gender': _gender ?? '',
              'city': _city.text.trim(),
              'province': _province ?? '',
            },
            devCode: sent ? null : code,
            devReason: EmailService.lastProblem,
          ),
        ),
      );
    } catch (e) {
      if (mounted) showToast(context, AuthService.friendlyError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    return Scaffold(
      body: BubblesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Column(
                        children: [
                          const JJLogo(size: 84),
                          const SizedBox(height: 14),
                          const Text('Create your account',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900)),
                          const SizedBox(height: 22),
                          Container(
                            padding: const EdgeInsets.all(22),
                            decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(28)),
                            child: Form(
                              key: _form,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  TextFormField(
                                    controller: _name,
                                    textCapitalization: TextCapitalization.words,
                                    decoration: inputDeco(
                                        'Full name', Icons.person_outline),
                                    validator: (v) =>
                                        (v == null || v.trim().length < 2)
                                            ? 'Enter your name'
                                            : null,
                                  ),
                                  const SizedBox(height: 14),
                                  TextFormField(
                                    controller: _email,
                                    keyboardType: TextInputType.emailAddress,
                                    decoration:
                                        inputDeco('Email', Icons.email_outlined),
                                    validator: (v) => (v == null ||
                                            !v.contains('@') ||
                                            !v.contains('.'))
                                        ? 'Enter a valid email'
                                        : null,
                                  ),
                                  const SizedBox(height: 14),
                                  TextFormField(
                                    controller: _username,
                                    autocorrect: false,
                                    decoration: inputDeco(
                                        'Username', Icons.alternate_email),
                                    validator: (v) => validateUsername(v),
                                  ),
                                  const SizedBox(height: 14),
                                  TextFormField(
                                    controller: _phone,
                                    keyboardType: TextInputType.phone,
                                    decoration: inputDeco(
                                        'Phone number (optional)',
                                        Icons.phone_outlined),
                                    validator: validatePhone,
                                  ),
                                  const SizedBox(height: 14),
                                  TextFormField(
                                    controller: _birthdayText,
                                    readOnly: true,
                                    decoration: inputDeco('Birthday',
                                        Icons.cake_outlined),
                                    validator: (v) => (v == null || v.isEmpty)
                                        ? 'Select your birthday'
                                        : null,
                                    onTap: () async {
                                      final d =
                                          await pickBirthday(context, _birthday);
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
                                    decoration: inputDeco(
                                        'Gender (optional)', Icons.wc_outlined),
                                    items: [
                                      for (final g in kGenders)
                                        DropdownMenuItem(
                                            value: g, child: Text(g)),
                                    ],
                                    onChanged: (v) => setState(() => _gender = v),
                                  ),
                                  const SizedBox(height: 14),
                                  DropdownButtonFormField<String>(
                                    value: _province,
                                    isExpanded: true,
                                    menuMaxHeight: 320,
                                    decoration: inputDeco(
                                        'Province', Icons.map_outlined),
                                    items: [
                                      for (final pv in kProvinces)
                                        DropdownMenuItem(
                                            value: pv, child: Text(pv)),
                                    ],
                                    validator: (v) =>
                                        v == null ? 'Select your province' : null,
                                    onChanged: (v) =>
                                        setState(() => _province = v),
                                  ),
                                  const SizedBox(height: 14),
                                  TextFormField(
                                    controller: _city,
                                    textCapitalization: TextCapitalization.words,
                                    decoration: inputDeco('City (optional)',
                                        Icons.location_city_outlined),
                                  ),
                                  const SizedBox(height: 14),
                                  TextFormField(
                                    controller: _pass,
                                    obscureText: _obscure,
                                    decoration: inputDeco(
                                      'Password',
                                      Icons.lock_outline,
                                      suffix: IconButton(
                                        icon: Icon(_obscure
                                            ? Icons.visibility_off
                                            : Icons.visibility),
                                        onPressed: () =>
                                            setState(() => _obscure = !_obscure),
                                      ),
                                    ),
                                    validator: (v) => (v == null || v.length < 6)
                                        ? 'At least 6 characters'
                                        : null,
                                  ),
                                  const SizedBox(height: 14),
                                  TextFormField(
                                    controller: _confirm,
                                    obscureText: _obscure,
                                    decoration: inputDeco(
                                        'Confirm password', Icons.lock_outline),
                                    validator: (v) => v != _pass.text
                                        ? 'Passwords do not match'
                                        : null,
                                  ),
                                  const SizedBox(height: 22),
                                  GradientButton(
                                      label: 'Send verification code',
                                      loading: _loading,
                                      onPressed: _register),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Text('Already have an account?'),
                                      TextButton(
                                          onPressed: () => Navigator.pop(context),
                                          child: const Text('Log In')),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
