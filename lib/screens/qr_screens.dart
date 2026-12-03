import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../core/qr_codec.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/db_service.dart';
import '../widgets/bubbles_backdrop.dart';
import '../widgets/common.dart';
import 'chat_screen.dart';

/// Shows the signed-in user's own QR code so friends can scan it.
class MyQrScreen extends StatelessWidget {
  /// When set, shows this person's code (Share contact). Otherwise your own.
  final AppUser? user;
  const MyQrScreen({super.key, this.user});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    final u = user ?? Db.userNow(Db.me);
    if (u == null) return const Scaffold(body: SizedBox.shrink());
    final data = QrCodec.encode(u);
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text(user == null ? 'My QR Code' : 'Share contact'),
      ),
      body: BubblesBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 56, 24, 24),
              child: Column(
                children: [
                  Container(
                    width: 320,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x44000000),
                            blurRadius: 24,
                            offset: Offset(0, 10)),
                      ],
                    ),
                    child: Column(
                      children: [
                        UserAvatar(
                            photoUrl: u.photoUrl, name: u.name, radius: 36),
                        const SizedBox(height: 12),
                        Text(u.name,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF14213D))),
                        const SizedBox(height: 2),
                        Text(u.email,
                            style: const TextStyle(color: Color(0xFF7B8794))),
                        const SizedBox(height: 18),
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            QrImageView(
                              data: data,
                              version: QrVersions.auto,
                              size: 220,
                              padding: EdgeInsets.zero,
                              backgroundColor: Colors.white,
                              errorCorrectionLevel: QrErrorCorrectLevel.H,
                              eyeStyle: const QrEyeStyle(
                                  eyeShape: QrEyeShape.circle,
                                  color: AppColors.deepBlue),
                              dataModuleStyle: const QrDataModuleStyle(
                                  dataModuleShape: QrDataModuleShape.circle,
                                  color: AppColors.deepBlue),
                            ),
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16)),
                              child: const JJLogo(size: 42),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                            user == null
                                ? 'Scan to add me on J&J Messenger'
                                : 'Scan to add ${u.name} on J&J Messenger',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: Color(0xFF7B8794),
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: 320,
                    child: GradientButton(
                      label: 'Scan a QR code',
                      icon: Icons.qr_code_scanner,
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const ScanQrScreen())),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: data));
                      if (context.mounted) {
                        showToast(context, 'Code copied. Share it with a friend.');
                      }
                    },
                    icon: const Icon(Icons.copy, size: 18),
                    label: const Text('Copy my code'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Camera scanner for other users' QR codes (with a manual entry fallback).
class ScanQrScreen extends StatefulWidget {
  const ScanQrScreen({super.key});

  @override
  State<ScanQrScreen> createState() => _ScanQrScreenState();
}

class _ScanQrScreenState extends State<ScanQrScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: const [BarcodeFormat.qrCode],
  );
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    if (mounted) showToast(context, msg);
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_busy) return;
    for (final b in capture.barcodes) {
      final raw = b.rawValue;
      if (raw == null) continue;
      _busy = true;
      await _handleCode(raw);
      _busy = false;
      return;
    }
  }

  Future<void> _handleCode(String raw) async {
    final scanned = QrCodec.decode(raw);
    if (scanned == null) {
      _toast('That is not a J&J Messenger QR code.');
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      return;
    }
    if (scanned.uid == Db.me) {
      _toast("That's your own QR code.");
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      return;
    }
    final user = Db.importUser(scanned);
    if (!mounted) return;
    final action = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Add contact?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            UserAvatar(photoUrl: user.photoUrl, name: user.name, radius: 36),
            const SizedBox(height: 12),
            Text(user.name,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            if (user.email.isNotEmpty)
              Text(user.email, style: TextStyle(color: AppColors.muted)),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, 'cancel'),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(c, 'add'),
              child: const Text('Add contact')),
          FilledButton(
              onPressed: () => Navigator.pop(c, 'chat'),
              child: const Text('Message')),
        ],
      ),
    );
    if (!mounted) return;
    if (action == 'add') {
      await Db.addContact(user.uid);
      _toast('${user.name} added to contacts');
      if (mounted) Navigator.pop(context);
    } else if (action == 'chat') {
      await Db.addContact(user.uid);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(
            chatId: Db.directId(Db.me, user.uid),
            isGroup: false,
            peerId: user.uid,
          ),
        ),
      );
    }
  }

  Future<void> _enterCode() async {
    final c = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Enter code'),
        content: TextField(
          controller: c,
          maxLines: 3,
          decoration: const InputDecoration(
              hintText: 'Paste the code that starts with jjmessenger://'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(d, c.text),
              child: const Text('Add')),
        ],
      ),
    );
    c.dispose();
    if (text != null && text.trim().isNotEmpty && !_busy) {
      _busy = true;
      await _handleCode(text);
      _busy = false;
    }
  }

  Widget _roundButton(IconData icon, String label, VoidCallback onTap) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(32),
          child: Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
                color: Colors.white24, shape: BoxShape.circle),
            child: Icon(icon, color: Colors.white),
          ),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: const Text('Scan QR code'),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: MobileScanner(
              controller: _controller,
              onDetect: _onDetect,
              errorBuilder: (context, error, child) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.no_photography,
                          color: Colors.white70, size: 56),
                      const SizedBox(height: 14),
                      const Text(
                          'The camera is not available, or permission was denied.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white, fontSize: 16)),
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        onPressed: _enterCode,
                        icon: const Icon(Icons.keyboard),
                        label: const Text('Enter code instead'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          IgnorePointer(
            child: Center(
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white, width: 3),
                  borderRadius: BorderRadius.circular(26),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 36,
            child: SafeArea(
              child: Column(
                children: [
                  const Text('Point the camera at a J&J Messenger QR code',
                      style: TextStyle(color: Colors.white, fontSize: 14)),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _roundButton(Icons.flash_on, 'Flash', () async {
                        try {
                          await _controller.toggleTorch();
                        } catch (_) {}
                      }),
                      _roundButton(Icons.cameraswitch, 'Flip', () async {
                        try {
                          await _controller.switchCamera();
                        } catch (_) {}
                      }),
                      _roundButton(Icons.keyboard, 'Enter code', _enterCode),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
