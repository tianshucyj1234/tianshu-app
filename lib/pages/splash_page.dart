import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';

/// 启动页：七点连线 → 汇聚 → 显字（青灰基调，克制）
class SplashPage extends StatefulWidget {
  final VoidCallback onDone;
  const SplashPage({super.key, required this.onDone});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3600))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onDone();
    })..forward();

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEDF3F3),
      body: MeshWavesBackground(
        child: Center(
          child: AnimatedBuilder(
            animation: _c,
            builder: (c, _) {
              final t = _c.value;
              final stars = t < .62 ? t / .62 : 1.0;
              final textIn = t < .62 ? 0.0 : (t - .62) / .38;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 236, height: 150,
                    child: Stack(alignment: Alignment.center, children: [
                      // 背后一层极淡玻璃光晕
                      Container(
                        width: 190, height: 120,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(60),
                          gradient: RadialGradient(colors: [
                            Colors.white.withOpacity(.55 * stars),
                            Colors.white.withOpacity(0),
                          ]),
                        ),
                      ),
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _ConstellationPainter(stars),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 26),
                  Opacity(
                    opacity: textIn.clamp(0.0, 1.0),
                    child: Column(children: [
                      const Text('天枢论坛', style: TextStyle(
                          fontSize: 30, letterSpacing: 12,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF22383A))),
                      const SizedBox(height: 10),
                      Text('TIANSHU FORUM', style: TextStyle(
                          fontSize: 10.5, letterSpacing: 6,
                          color: const Color(0xFF22383A).withOpacity(.45))),
                      const SizedBox(height: 18),
                      Container(
                        width: 42 * textIn.clamp(0.0, 1.0), height: 1,
                        color: const Color(0xFF7FA9AD).withOpacity(.5),
                      ),
                    ]),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ConstellationPainter extends CustomPainter {
  final double progress;
  _ConstellationPainter(this.progress);

  // 北斗七星相对位置
  static const _pts = [
    Offset(.08, .62), Offset(.26, .52), Offset(.42, .44), Offset(.56, .40),
    Offset(.70, .28), Offset(.83, .33), Offset(.95, .21),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final p = <Offset>[];
    for (final o in _pts) {
      p.add(Offset(o.dx * size.width, o.dy * size.height));
    }
    // 连线
    final line = Paint()
      ..color = const Color(0xFF3E6669).withOpacity(.22 * progress)
      ..strokeWidth = 1;
    for (var i = 0; i < p.length - 1; i++) {
      canvas.drawLine(p[i], p[i + 1], line);
    }
    // 星点
    for (var i = 0; i < p.length; i++) {
      final r = (i == 0 ? 4.2 : 3.0) * (0.4 + progress * 0.6);
      final glow = Paint()
        ..color = const Color(0xFF7FA9AD).withOpacity(.18 * progress);
      canvas.drawCircle(p[i], r * 4, glow);
      canvas.drawCircle(p[i], r, Paint()..color = const Color(0xFF2E4E50));
    }
  }

  @override
  bool shouldRepaint(_ConstellationPainter old) => old.progress != progress;
}
