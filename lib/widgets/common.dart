import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/db_service.dart';

/// Original J&J Messenger logo: two overlapping chat bubbles, a crown and the J&J mark.
class JJLogo extends StatelessWidget {
  final double size;
  const JJLogo({super.key, this.size = 100});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    final s = size;
    return SizedBox(
      width: s,
      height: s,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(s * 0.26),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF5CC8FF), Color(0xFF1E6BFF)],
              ),
              border: Border.all(color: Colors.white, width: s * 0.03),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x55000000),
                    blurRadius: 14,
                    offset: Offset(0, 6)),
              ],
            ),
          ),
          Positioned(
            right: s * 0.10,
            top: s * 0.28,
            child: _bubble(s * 0.42, AppColors.purple),
          ),
          Positioned(
            left: s * 0.12,
            top: s * 0.14,
            child: _bubble(s * 0.48, const Color(0xFF0B57F0)),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: s * 0.06,
            child: Center(
              child: Text(
                'J&J',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: s * 0.27,
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                  shadows: const [
                    Shadow(color: Color(0xFF0B3FCC), blurRadius: 0, offset: Offset(2, 2)),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: s * 0.02,
            top: -s * 0.10,
            child: Transform.rotate(
              angle: -0.35,
              child: CustomPaint(
                size: Size(s * 0.30, s * 0.22),
                painter: CrownPainter(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bubble(double size, Color color) => Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.chat_bubble, size: size, color: color),
          Padding(
            padding: EdgeInsets.only(bottom: size * 0.08),
            child: Icon(Icons.more_horiz, size: size * 0.5, color: Colors.white),
          ),
        ],
      );
}

class CrownPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final path = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.25)
      ..lineTo(w * 0.25, h * 0.6)
      ..lineTo(w * 0.5, 0)
      ..lineTo(w * 0.75, h * 0.6)
      ..lineTo(w, h * 0.25)
      ..lineTo(w, h)
      ..close();
    final fill = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFE066), Color(0xFFFFA000)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(path, fill);
    canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0xFFB36B00));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Returns the picked image for an in-memory url (demo mode), or null.
ImageProvider? imageFor(String url) {
  final bytes = Db.bytesFor(url);
  return bytes == null ? null : MemoryImage(bytes);
}

class UserAvatar extends StatelessWidget {
  final String photoUrl;
  final String name;
  final double radius;
  final bool showOnline;
  final bool isGroup;

  const UserAvatar({
    super.key,
    required this.photoUrl,
    required this.name,
    this.radius = 26,
    this.showOnline = false,
    this.isGroup = false,
  });

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    final img = imageFor(photoUrl);
    final hasPhoto = img != null;
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    return Stack(
      clipBehavior: Clip.none,
      children: [
        CircleAvatar(
          radius: radius,
          backgroundColor: AppColors.blue,
          backgroundImage: img,
          child: hasPhoto
              ? null
              : Container(
                  decoration: const BoxDecoration(
                      gradient: AppColors.gradient, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  width: radius * 2,
                  height: radius * 2,
                  child: isGroup
                      ? Icon(Icons.groups, color: Colors.white, size: radius)
                      : Text(initial,
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: radius * 0.85,
                              fontWeight: FontWeight.bold)),
                ),
        ),
        if (showOnline)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: radius * 0.5,
              height: radius * 0.5,
              decoration: BoxDecoration(
                color: AppColors.online,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.surface, width: 2),
              ),
            ),
          ),
      ],
    );
  }
}

class GradientButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;

  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    final enabled = onPressed != null && !loading;
    return Opacity(
      opacity: enabled ? 1 : 0.6,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: enabled ? onPressed : null,
          child: Ink(
            height: 52,
            decoration: BoxDecoration(
              gradient: AppColors.gradient,
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x331E6BFF),
                    blurRadius: 12,
                    offset: Offset(0, 6)),
              ],
            ),
            child: Center(
              child: loading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.4, color: Colors.white))
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          Icon(icon, color: Colors.white, size: 20),
                          const SizedBox(width: 8),
                        ],
                        Text(label,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700)),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

InputDecoration inputDeco(String label, IconData icon, {Widget? suffix}) =>
    InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: AppColors.blue),
      suffixIcon: suffix,
      filled: true,
      fillColor: AppColors.field,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.blue, width: 1.5),
      ),
    );

void showToast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));
}

/// Listens to one user and caches the stream so rebuilds do not resubscribe.
class UserBuilder extends StatefulWidget {
  final String uid;
  final Widget Function(BuildContext context, AppUser? user) builder;
  const UserBuilder({super.key, required this.uid, required this.builder});

  @override
  State<UserBuilder> createState() => _UserBuilderState();
}

class _UserBuilderState extends State<UserBuilder> {
  late Stream<AppUser?> _stream = Db.userStream(widget.uid);

  @override
  void didUpdateWidget(covariant UserBuilder old) {
    super.didUpdateWidget(old);
    if (old.uid != widget.uid) _stream = Db.userStream(widget.uid);
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    return StreamBuilder<AppUser?>(
        stream: _stream,
        builder: (c, s) => widget.builder(c, s.data),
      );
  }
}

class SectionEmpty extends StatelessWidget {
  final IconData icon;
  final String text;
  const SectionEmpty({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // rebuild when the theme changes
    return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 64, color: AppColors.blue.withOpacity(0.35)),
              const SizedBox(height: 12),
              Text(text,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted, fontSize: 15)),
            ],
          ),
        ),
      );
  }
}
