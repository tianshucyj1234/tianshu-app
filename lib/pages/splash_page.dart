/// 开屏动画
import 'dart:async';
import 'package:flutter/material.dart';
import '../widgets/glass.dart';

/// 开屏：柔光扩散 → 标题浮现（极简、克制，不画点线）
class SplashPage extends StatefulWidget {
  final VoidCallback onDone;
  const SplashPage({super.key, required this.onDone});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3200));

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) widget.onDone();
    });
    _c.forward();
    // 兜底：最长 3.2 秒必然进入主界面，避免卡在背景
    Timer(const Duration(milliseconds: 4000), () {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Align(
          alignment: const Alignment(0, 0.18),
          child: AnimatedBuilder(
            animation: _c,
            builder: (c, _) {
              final t = Curves.easeOutCubic.transform(_c.value);
              final titleIn = ((t - .22) / .50).clamp(0.0, 1.0);
              final subIn = ((t - .55) / .40).clamp(0.0, 1.0);
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 上方柔光：从中心扩散再收束
                  Opacity(
                    opacity: (0.80 * (1 - t * 0.28)).clamp(0.0, 1.0),
                    child: Transform.scale(
                      scale: 1 + 0.06 * (1 - t),
                      child: Container(
                      width: 132 + 118 * t, height: 132 + 118 * t,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(colors: [
                          const Color(0xFFBFE0E1).withOpacity(.80),
                          const Color(0xFFBFE0E1).withOpacity(.28),
                          const Color(0xFFBFE0E1).withOpacity(0),
                        ]),
                      ),
                      ),
                    ),
                  ),
                  // 上方：北斗七星逐颗点亮 + 连线
                  SizedBox(
                    height: 150,
                    child: CustomPaint(
                      painter: DashConstellation(titleIn),
                      size: const Size(double.infinity, 150),
                    ),
                  ),
                  Transform.translate(
                    offset: Offset(0, 44 * (1 - titleIn)),
                    child: Opacity(
                      opacity: titleIn,
                      child: const Text('天枢论坛', style: TextStyle(
                          fontSize: 35, letterSpacing: 14,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF14282A))),
                    ),
                  ),
                  const SizedBox(height: 14),
                  // 细线：从中心向两侧展开
                  Container(
                    width: 96 * titleIn, height: 1,
                    color: const Color(0xFF5E8A8D).withOpacity(.85),
                  ),
                  const SizedBox(height: 14),
                  Opacity(
                    opacity: subIn,
                    child: Text('TIANSHU FORUM', style: TextStyle(
                        fontSize: 10.5, letterSpacing: 7,
                        color: const Color(0xFF22383A).withOpacity(.62))),
                  ),
                ],
              );
            },
          ),
      ),
    );
  }
}

/// 北斗七星：按进度逐颗亮起并连线
class DashConstellation extends CustomPainter {
  final double t;
  DashConstellation(this.t);

  static const _pts = [
    Offset(0.06, 0.72), Offset(0.22, 0.58), Offset(0.38, 0.52),
    Offset(0.52, 0.44), Offset(0.68, 0.30), Offset(0.82, 0.36),
    Offset(0.95, 0.20),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final pts = _pts
        .map((o) => Offset(o.dx * size.width, o.dy * size.height))
        .toList();
    final line = Paint()
      ..color = const Color(0xFF3E6669).withOpacity(.28 * t)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < pts.length - 1; i++) {
      final seg = ((t * 6) - i).clamp(0.0, 1.0);
      if (seg <= 0) continue;
      canvas.drawLine(pts[i], pts[i] + (pts[i + 1] - pts[i]) * seg, line);
    }
    for (var i = 0; i < pts.length; i++) {
      final on = ((t * 7) - i).clamp(0.0, 1.0);
      if (on <= 0) continue;
      final r = (i == 0 ? 4.0 : 2.8) * on;
      canvas.drawCircle(pts[i], r * 3.5,
          Paint()..color = const Color(0xFF7FA9AD).withOpacity(.16 * on));
      canvas.drawCircle(pts[i], r,
          Paint()..color = const Color(0xFF2E4E50).withOpacity(.85 * on));
    }
  }

  @override
  bool shouldRepaint(DashConstellation old) => old.t != t;
}
