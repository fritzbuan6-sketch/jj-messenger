import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../services/auth_service.dart';
import '../widgets/bubbles_backdrop.dart';
import '../widgets/common.dart';

/// Forgot password: type your email, Firebase emails a reset link.
class ForgotPasswordScreen extends StatefulWidget {
  final String initialEmail;
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _email;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: widget.initialEmail.trim());
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  /// Firebase sends the person a link by email; the new password is chosen on
  /// that page, then they log in again.
  Future<void> _send() async {
    if (_busy || !_form.currentState!.validate()) return;
    final email = _email.text.trim();
    setState(() => _busy = true);
    try {
      await AuthService.sendPasswordReset(email);
      if (!mounted) return;
      showToast(context,
          'If $email has an account, a reset link is on its way. Check your Inbox and Spam folder, open the link, choose a new password, then log in.');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) showToast(context, AuthService.friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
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
                              const _ForgotIllustration(),
                              const SizedBox(height: 8),
                              const Text('Forgot password?',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w900)),
                              const SizedBox(height: 8),
                              Text(
                                  'Enter the email of your account. We will '
                                  'send a link to it, then you can '
                                  'choose a new password.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: AppColors.muted)),
                              const SizedBox(height: 20),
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
                                onFieldSubmitted: (_) => _send(),
                              ),
                              const SizedBox(height: 20),
                              GradientButton(
                                  label: 'Send link',
                                  loading: _busy,
                                  onPressed: _send),
                              const SizedBox(height: 6),
                              TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text('Back to Log In')),
                            ],
                          ),
                        ),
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

/// The picture on top of the Forgot password card: a lock with an envelope and
/// a key around it (drawn with Flutter widgets, no image file needed).
class _ForgotIllustration extends StatelessWidget {
  const _ForgotIllustration();

  Widget _badge(IconData icon, Color bg, double size) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: bg,
          shape: BoxShape.circle,
          boxShadow: const [
            BoxShadow(
                color: Color(0x331E6BFF), blurRadius: 14, offset: Offset(0, 6)),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: size * 0.5),
      );

  Widget _dot(double size, Color color) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle));

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 160,
      child: Center(
        child: SizedBox(
          width: 220,
          height: 160,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              // soft glow rings
              Container(
                  width: 156,
                  height: 156,
                  decoration: const BoxDecoration(
                      color: Color(0x141E6BFF), shape: BoxShape.circle)),
              Container(
                  width: 118,
                  height: 118,
                  decoration: const BoxDecoration(
                      color: Color(0x241E6BFF), shape: BoxShape.circle)),
              // the lock
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.blue, AppColors.deepBlue],
                  ),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x551E6BFF),
                        blurRadius: 22,
                        offset: Offset(0, 10)),
                  ],
                ),
                child: const Icon(Icons.lock_rounded,
                    color: Colors.white, size: 46),
              ),
              // envelope (the message we send)
              Positioned(
                right: 14,
                top: 10,
                child: _badge(
                    Icons.mark_email_unread_rounded, const Color(0xFF2ECC71), 46),
              ),
              // key
              Positioned(
                left: 18,
                bottom: 10,
                child: _badge(
                    Icons.vpn_key_rounded, const Color(0xFFFFA726), 40),
              ),
              // little sparkles
              Positioned(left: 30, top: 24, child: _dot(9, const Color(0x661E6BFF))),
              Positioned(right: 26, bottom: 26, child: _dot(12, const Color(0x4D2ECC71))),
              Positioned(
                  left: 4,
                  top: 74,
                  child: _dot(6, const Color(0x80FFA726))),
              const Positioned(
                right: 2,
                top: 78,
                child: Icon(Icons.auto_awesome,
                    size: 18, color: Color(0x991E6BFF)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
