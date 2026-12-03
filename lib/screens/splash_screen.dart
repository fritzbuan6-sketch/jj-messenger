import 'package:flutter/material.dart';
import '../widgets/bubbles_backdrop.dart';
import '../widgets/common.dart';

/// Opening screen: logo, ribbon and a loading bar, then the app starts.
class SplashScreen extends StatefulWidget {
  final VoidCallback onDone;
  const SplashScreen({super.key, required this.onDone});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _load = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3400));
  late final AnimationController _intro = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1300));
  late final AnimationController _bob = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2200))
    ..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    _intro.forward();
    _load.forward().whenComplete(() {
      Future<void>.delayed(const Duration(milliseconds: 250), () {
        if (mounted) widget.onDone();
      });
    });
  }

  @override
  void dispose() {
    _load.dispose();
    _intro.dispose();
    _bob.dispose();
    super.dispose();
  }

  String _message(double p) {
    if (p < 0.3) return 'Preparing your chats…';
    if (p < 0.6) return 'Connecting with friends…';
    if (p < 0.9) return 'Loading stickers & themes…';
    return 'Almost ready!';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BubblesBackdrop(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      const Spacer(flex: 2),
                      AnimatedBuilder(
                        animation: Listenable.merge([_intro, _bob]),
                        builder: (context, _) {
                          final scale =
                              Curves.elasticOut.transform(_intro.value);
                          final dy = (_bob.value - 0.5) * 14;
                          return Transform.translate(
                            offset: Offset(0, dy),
                            child: Transform.scale(
                                scale: scale, child: const JJLogo(size: 150)),
                          );
                        },
                      ),
                      const SizedBox(height: 22),
                      FadeTransition(
                        opacity: CurvedAnimation(
                            parent: _intro, curve: const Interval(0.4, 1)),
                        child: const Column(
                          children: [
                            Text('J&J Messenger',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 36,
                                    fontWeight: FontWeight.w900,
                                    fontStyle: FontStyle.italic,
                                    shadows: [
                                      Shadow(
                                          color: Color(0xFF0B3FCC),
                                          offset: Offset(2, 3))
                                    ])),
                            SizedBox(height: 6),
                            Text('Chat • Connect • Stay Close',
                                style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 16,
                                    fontStyle: FontStyle.italic)),
                          ],
                        ),
                      ),
                      const Spacer(flex: 2),
                      Transform.rotate(
                        angle: -0.05,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 26, vertical: 11),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                                colors: [Color(0xFFFFE066), Color(0xFFFFB300)]),
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: const [
                              BoxShadow(
                                  color: Color(0x55000000),
                                  blurRadius: 10,
                                  offset: Offset(0, 5)),
                            ],
                          ),
                          child: const Text('Always Together with J&J! ♡',
                              style: TextStyle(
                                  color: Color(0xFF5D3A00),
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                  fontStyle: FontStyle.italic)),
                        ),
                      ),
                      const SizedBox(height: 30),
                      AnimatedBuilder(
                        animation: _load,
                        builder: (context, _) {
                          final p = Curves.easeInOut.transform(_load.value);
                          return Column(
                            children: [
                              Container(
                                width: 250,
                                height: 16,
                                padding: const EdgeInsets.all(2.5),
                                decoration: BoxDecoration(
                                  color: Colors.white24,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                      color: Colors.white70, width: 1.5),
                                ),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: FractionallySizedBox(
                                    widthFactor: p.clamp(0.02, 1.0),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(colors: [
                                          Color(0xFFFFE066),
                                          Color(0xFFFF9800)
                                        ]),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text('${(p * 100).round()}%  •  ${_message(p)}',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600)),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 44),
                    ],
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
