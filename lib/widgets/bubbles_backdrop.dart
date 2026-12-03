import 'dart:math';
import 'package:flutter/material.dart';
import '../core/theme.dart';

/// Blue-purple gradient with soft bubbles floating up. Used on splash and login.
class BubblesBackdrop extends StatefulWidget {
  final Widget? child;
  const BubblesBackdrop({super.key, this.child});

  @override
  State<BubblesBackdrop> createState() => _BubblesBackdropState();
}

class _Bubble {
  final double x;
  final double size;
  final int loops;
  final double phase;
  final bool ring;
  const _Bubble(this.x, this.size, this.loops, this.phase, this.ring);
}

class _BubblesBackdropState extends State<BubblesBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(seconds: 26))
    ..repeat();

  late final List<_Bubble> _bubbles = () {
    final r = Random(7);
    return List.generate(
      18,
      (i) => _Bubble(r.nextDouble(), 10 + r.nextDouble() * 46,
          1 + r.nextInt(3), r.nextDouble(), r.nextBool()),
    );
  }();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
            decoration: BoxDecoration(gradient: AppColors.backdrop)),
        IgnorePointer(
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) => CustomPaint(
                size: Size.infinite,
                painter: _BubblesPainter(_bubbles, _c.value),
              ),
            ),
          ),
        ),
        if (widget.child != null) widget.child!,
      ],
    );
  }
}

class _BubblesPainter extends CustomPainter {
  final List<_Bubble> bubbles;
  final double value;
  _BubblesPainter(this.bubbles, this.value);

  @override
  void paint(Canvas canvas, Size size) {
    for (final b in bubbles) {
      final t = (value * b.loops + b.phase) % 1.0;
      final y = size.height + b.size - t * (size.height + b.size * 2);
      final x = b.x * size.width + sin(t * 6.283 * 2 + b.phase * 6) * 14;
      final paint = Paint()
        ..color = Colors.white.withOpacity(b.ring ? 0.28 : 0.10 + b.size / 600)
        ..style = b.ring ? PaintingStyle.stroke : PaintingStyle.fill
        ..strokeWidth = 2;
      canvas.drawCircle(Offset(x, y), b.size / 2, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _BubblesPainter old) => old.value != value;
}
