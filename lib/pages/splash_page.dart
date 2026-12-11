/// 开屏：一枚呼吸的环 + 标题浮现（极简、克制）
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

class SplashPage extends StatefulWidget {
  final VoidCallback onDone;
  const SplashPage({super.key, required this.onDone});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2600));

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) widget.onDone();
    });
    _c.forward();
    Timer(const Duration(milliseconds: 3400), () {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AnimatedBuilder(
        animation: _c,
        builder: (c, _) {
          final t = _c.value;
          final intro = Curves.easeOutCubic.transform(
              ((t - .05) / .45).clamp(0.0, 1.0));
          final titleIn = Curves.easeOutCubic.transform(
              ((t - .30) / .42).clamp(0.0, 1.0));
          final subIn = Curves.easeOutCubic.transform(
              ((t - .58) / .34).clamp(0.0, 1.0));
          return Stack(
            alignment: Alignment.center,
            children: [
              // 环：两圈极细的圆，缓慢外扩并淡出
              CustomPaint(
                size: Size.infinite,
                painter: _RingPainter(t),
              ),
              // 中心极淡的柔光
              Opacity(
                opacity: 0.55 * (1 - t * .35),
                child: Container(
                  width: 150 + 40 * intro,
                  height: 150 + 40 * intro,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [
                      const Color(0xFF9FC9CB).withOpacity(.34),
                      const Color(0xFF9FC9CB).withOpacity(0),
                    ]),
                  ),
                ),
              ),
              Column(mainAxisSize: MainAxisSize.min, children: [
                Transform.translate(
                  offset: Offset(0, 10 * (1 - titleIn)),
                  child: Opacity(
                    opacity: titleIn,
                    child: Text(
                      '天枢论坛',
                      style: TextStyle(
                        fontSize: 34,
                        // 字距从松到紧，收束感
                        letterSpacing: 22 - 8 * titleIn,
                        fontWeight: FontWeight.w400,
                        color: const Color(0xFF14282A)
                            .withOpacity(.92),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                // 细线：从中心向两侧展开
                Container(
                  width: 108 * titleIn,
                  height: 0.8,
                  color: const Color(0xFF4C7A7D).withOpacity(.55),
                ),
                const SizedBox(height: 18),
                Opacity(
                  opacity: subIn,
                  child: Text(
                    'TIANSHU  FORUM',
                    style: TextStyle(
                      fontSize: 9.5,
                      letterSpacing: 8,
                      color: const Color(0xFF22383A).withOpacity(.50),
                    ),
                  ),
                ),
              ]),
            ],
          );
        },
      ),
    );
  }
}

/// 两圈缓慢外扩的细环 + 一枚小点
class _RingPainter extends CustomPainter {
  final double t;
  _RingPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final maxR = math.min(size.width, size.height) * .42;

    for (var i = 0; i < 2; i++) {
      final p = ((t + i * .34) % 1.0);
      final r = 40 + maxR * Curves.easeOutCubic.transform(p);
      final a = (1 - p) * (1 - p) * .20 * (i == 0 ? 1 : .6);
      if (a <= 0) continue;
      canvas.drawCircle(
        c, r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .9
          ..color = const Color(0xFF5E8A8D).withOpacity(a),
      );
    }

    // 中心小点：极小的实心圆，做视觉锚点
    canvas.drawCircle(
      c, 1.6,
      Paint()..color = const Color(0xFF3E6669).withOpacity(.30),
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.t != t;
}
