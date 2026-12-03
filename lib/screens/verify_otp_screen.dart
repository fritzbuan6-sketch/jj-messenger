import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../services/auth_service.dart';
import '../services/email_service.dart';
import '../services/otp_service.dart';
import '../widgets/bubbles_backdrop.dart';
import '../widgets/common.dart';
import 'new_password_screen.dart';

/// Type the 6-digit code sent to the email.
///  - register: the account is created only after the code is correct.
///  - reset (Forgot password): the next screen lets the user set a new password.
/// When the code expires a new one is generated and emailed automatically.
class VerifyOtpScreen extends StatefulWidget {
  final String name;
  final String email;
  final String password;
  final Map<String, String> profile; // username, phone, birthday, gender, city
  final bool reset;

  /// Demo fallback: set only when the email could not be sent.
  final String? devCode;
  final String? devReason;

  const VerifyOtpScreen({
    super.key,
    required this.name,
    required this.email,
    this.password = '',
    this.profile = const {},
    this.reset = false,
    this.devCode,
    this.devReason,
  });

  @override
  State<VerifyOtpScreen> createState() => _VerifyOtpScreenState();
}

class _VerifyOtpScreenState extends State<VerifyOtpScreen> {
  final TextEditingController _ctrl = TextEditingController();
  final FocusNode _focus = FocusNode();
  Timer? _timer;
  int _cooldown = 0;
  bool _busy = false;
  String? _error;
  Timer? _expiryTimer;
  String? _devCode;
  String? _devReason;
  int _expiryLeft = 0;
  int _autoRenewals = 0;
  bool _renewing = false;
  static const int _maxAutoRenewals = 3;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (mounted) setState(() {});
    });
    _devCode = widget.devCode;
    _devReason = widget.devReason;
    _startCooldown();
    _startExpiryWatch();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _expiryTimer?.cancel();
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    _cooldown = OtpService.cooldownLeft(widget.email).inSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      final left = OtpService.cooldownLeft(widget.email).inSeconds;
      setState(() => _cooldown = left);
      if (left <= 0) t.cancel();
    });
  }

  String get _maskedEmail {
    final parts = widget.email.split('@');
    if (parts.length != 2) return widget.email;
    final name = parts[0];
    final shown = name.isEmpty ? '' : name[0];
    return '$shown***@${parts[1]}';
  }

  /// Checks every second. When the code has expired, a new one is generated
  /// and emailed automatically (at most [_maxAutoRenewals] times, so an
  /// abandoned screen cannot keep sending emails).
  void _startExpiryWatch() {
    _expiryTimer?.cancel();
    _expiryLeft = OtpService.expiresIn(widget.email).inSeconds;
    _expiryTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _expiryLeft = OtpService.expiresIn(widget.email).inSeconds);
      if (OtpService.needsRenewal(widget.email)) _autoRenew();
    });
  }

  Future<void> _autoRenew() async {
    if (_renewing || _busy) return;
    if (_autoRenewals >= _maxAutoRenewals) {
      _expiryTimer?.cancel();
      if (mounted) {
        setState(() => _error = 'Code expired. Tap Resend code to get a new one.');
      }
      return;
    }
    _renewing = true;
    _autoRenewals++;
    final ok = await _sendNewCode();
    if (ok && mounted) {
      setState(() => _error = null);
      showToast(context, _devCode == null
          ? 'Your code expired. A new code was sent to your email.'
          : 'Your code expired. A new code was generated.');
    }
    _renewing = false;
  }

  /// Generates a fresh code and emails it. Returns true if it was sent.
  Future<bool> _sendNewCode() async {
    try {
      final code = OtpService.generate(widget.email);
      final sent = await EmailService.sendOtp(
          toEmail: widget.email,
          toName: widget.name,
          code: code,
          reset: widget.reset);
      _ctrl.clear();
      if (mounted) {
        setState(() {
          _devCode = sent ? null : code;
          _devReason = sent ? null : EmailService.lastProblem;
        });
        _startCooldown();
        _startExpiryWatch();
      }
      return true;
    } catch (e) {
      if (mounted) {
        setState(() => _error = AuthService.friendlyError(e));
        _expiryTimer?.cancel();
      }
      return false;
    }
  }

  Future<void> _resend() async {
    if (_cooldown > 0 || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    _autoRenewals = 0; // a manual resend gives automatic renewal a fresh start
    final ok = await _sendNewCode();
    if (mounted) {
      if (ok) {
        showToast(context, _devCode == null
            ? 'A new code was sent to your email.'
            : 'A new code was generated.');
      }
      setState(() => _busy = false);
    }
  }

  Future<void> _verify() async {
    if (_busy || _ctrl.text.length != OtpService.length) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = OtpService.verify(widget.email, _ctrl.text);
    if (!result.ok) {
      _ctrl.clear();
      setState(() {
        _busy = false;
        _error = result.message;
      });
      if (OtpService.needsRenewal(widget.email)) _autoRenew();
      return;
    }
    if (widget.reset) {
      // Code is correct: let the user type a new password.
      Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => NewPasswordScreen(email: widget.email)));
      return;
    }
    try {
      // The code is correct: now (and only now) the account is created.
      await AuthService.register(widget.name, widget.email, widget.password,
          profile: widget.profile);
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = AuthService.friendlyError(e);
        });
      }
    }
  }

  Widget _boxes() {
    final text = _ctrl.text;
    return GestureDetector(
      onTap: () => _focus.requestFocus(),
      child: Stack(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(OtpService.length, (i) {
              final filled = i < text.length;
              final active = i == text.length && _focus.hasFocus;
              return Container(
                width: 42,
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.field,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _error != null
                        ? AppColors.danger
                        : (active ? AppColors.blue : Colors.transparent),
                    width: 2,
                  ),
                ),
                child: Text(filled ? text[i] : '',
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.w800)),
              );
            }),
          ),
          // Invisible field that receives the typing / paste.
          Positioned.fill(
            child: Opacity(
              opacity: 0,
              child: TextField(
                controller: _ctrl,
                focusNode: _focus,
                autofocus: true,
                keyboardType: TextInputType.number,
                maxLength: OtpService.length,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                    counterText: '', border: InputBorder.none),
                onChanged: (v) {
                  setState(() => _error = null);
                  if (v.length == OtpService.length) _verify();
                },
              ),
            ),
          ),
        ],
      ),
    );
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
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Icon(Icons.mark_email_read_outlined,
                                size: 52, color: AppColors.blue),
                            const SizedBox(height: 12),
                            const Text('Verify your email',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontSize: 22, fontWeight: FontWeight.w900)),
                            const SizedBox(height: 8),
                            Text(
                                'We sent a 6-digit code to $_maskedEmail. '
                                '${widget.reset ? 'Enter it to reset your password.' : 'Enter it to create your account.'}',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: AppColors.muted)),
                            const SizedBox(height: 6),
                            Text(
                                _expiryLeft > 0
                                    ? 'Code expires in ${_expiryLeft ~/ 60}:${(_expiryLeft % 60).toString().padLeft(2, '0')}'
                                    : 'Sending a new code...',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    color: AppColors.muted,
                                    fontWeight: FontWeight.w600)),
                            const SizedBox(height: 22),
                            if (_devCode != null)
                              Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.field,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Column(
                                  children: [
                                    Text('Demo mode: email not sent yet',
                                        style: TextStyle(
                                            color: AppColors.muted,
                                            fontWeight: FontWeight.w700)),
                                    const SizedBox(height: 4),
                                    SelectableText(_devCode!,
                                        style: const TextStyle(
                                            fontSize: 26,
                                            letterSpacing: 6,
                                            fontWeight: FontWeight.w900)),
                                    if (_devReason != null) ...[
                                      const SizedBox(height: 4),
                                      Text(_devReason!,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                              color: AppColors.muted,
                                              fontSize: 11)),
                                    ],
                                  ],
                                ),
                              ),
                            _boxes(),
                            if (_error != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Text(_error!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        color: AppColors.danger,
                                        fontWeight: FontWeight.w600)),
                              ),
                            const SizedBox(height: 20),
                            GradientButton(
                              label: widget.reset ? 'Verify' : 'Verify & Create Account',
                              loading: _busy,
                              onPressed: _ctrl.text.length == OtpService.length
                                  ? _verify
                                  : null,
                            ),
                            const SizedBox(height: 6),
                            TextButton(
                              onPressed: (_cooldown > 0 || _busy) ? null : _resend,
                              child: Text(_cooldown > 0
                                  ? 'Resend code in ${_cooldown}s'
                                  : 'Resend code'),
                            ),
                          ],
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
