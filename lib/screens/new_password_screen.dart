import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../services/auth_service.dart';
import '../widgets/bubbles_backdrop.dart';
import '../widgets/common.dart';

/// Forgot password, last step: choose a new password.
/// Only reachable after the 6-digit email code was entered correctly.
class NewPasswordScreen extends StatefulWidget {
  final String email;
  const NewPasswordScreen({super.key, required this.email});

  @override
  State<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends State<NewPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;
  bool _busy = false;

  @override
  void dispose() {
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await AuthService.resetPassword(widget.email, _new.text);
      if (!mounted) return;
      Navigator.of(context).popUntil((r) => r.isFirst);
      showToast(context, 'Password changed. You can now log in.');
    } catch (e) {
      if (!mounted) return;
      showToast(context, AuthService.friendlyError(e));
      setState(() => _busy = false);
      // Verification used up or expired: start again from the login screen.
      Navigator.of(context).popUntil((r) => r.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    return Scaffold(
      body: BubblesBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(28)),
                  child: Form(
                    key: _form,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Icon(Icons.verified_user_outlined,
                            size: 52, color: AppColors.blue),
                        const SizedBox(height: 12),
                        const Text('Create a new password',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: 22, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 8),
                        Text('Your email is verified. Choose a new password '
                            'for ${widget.email}.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.muted)),
                        const SizedBox(height: 20),
                        TextFormField(
                          controller: _new,
                          obscureText: _obscure,
                          decoration: inputDeco('New password', Icons.lock_outline,
                              suffix: IconButton(
                                icon: Icon(_obscure
                                    ? Icons.visibility
                                    : Icons.visibility_off),
                                onPressed: () =>
                                    setState(() => _obscure = !_obscure),
                              )),
                          validator: (v) => (v == null || v.length < 6)
                              ? 'At least 6 characters'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _confirm,
                          obscureText: _obscure,
                          decoration: inputDeco(
                              'Confirm new password', Icons.lock_outline),
                          validator: (v) =>
                              v != _new.text ? 'Passwords do not match' : null,
                          onFieldSubmitted: (_) => _save(),
                        ),
                        const SizedBox(height: 20),
                        GradientButton(
                            label: 'Save new password',
                            loading: _busy,
                            onPressed: _save),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
