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
          alignment: const Alignment(0, -0.06),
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
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: SizedBox(
                      height: 132,
                      child: CustomPaint(
                        painter: DashConstellation(titleIn),
                        size: const Size(double.infinity, 132),
                      ),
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

/// 北斗七星：极细连线 + 柔光星点（克制、精致）
class DashConstellation extends CustomPainter {
  final double t;
  DashConstellation(this.t);

  // 真实北斗七星的相对位置（天璇-天枢-天玑-天权-玉衡-开阳-摇光）
  static const _pts = [
    Offset(0.10, 0.66), Offset(0.24, 0.60), Offset(0.40, 0.56),
    Offset(0.54, 0.50), Offset(0.70, 0.38), Offset(0.84, 0.44),
    Offset(0.94, 0.26),
  ];
  // 星等：越亮越大（天枢、玉衡最亮）
  static const _mag = [1.0, 0.72, 0.82, 0.68, 1.0, 0.62, 0.78];

  @override
  void paint(Canvas canvas, Size size) {
    final pts = _pts
        .map((o) => Offset(o.dx * size.width, o.dy * size.height))
        .toList();

    // ① 连线：极细、逐段生长、带渐变透明度
    for (var i = 0; i < pts.length - 1; i++) {
      final seg = ((t * 1.15) * 6 - i).clamp(0.0, 1.0);
      if (seg <= 0) continue;
      final a = pts[i];
      final b = a + (pts[i + 1] - a) * seg;
      final shader = const LinearGradient(
        colors: [Color(0x00000000), Color(0x553E6669), Color(0x00000000)],
        stops: [0, .5, 1],
      ).createShader(Rect.fromPoints(a, b));
      canvas.drawLine(a, b, Paint()
        ..shader = shader
        ..strokeWidth = 0.9
        ..strokeCap = StrokeCap.round);
    }

    // ② 星点：三层柔光 + 核心实心
    for (var i = 0; i < pts.length; i++) {
      final on = ((t * 1.25) * 7 - i).clamp(0.0, 1.0);
      if (on <= 0) continue;
      final base = 1.5 + 1.6 * _mag[i];
      final r = base * (0.55 + 0.45 * on);

      // 外圈光晕
      canvas.drawCircle(
        pts[i], r * 6.5,
        Paint()
          ..shader = RadialGradient(colors: [
            const Color(0xFF8FBFC2).withOpacity(.13 * on),
            const Color(0xFF8FBFC2).withOpacity(0),
          ]).createShader(
              Rect.fromCircle(center: pts[i], radius: r * 6.5)),
      );
      // 内圈柔光
      canvas.drawCircle(
        pts[i], r * 2.2,
        Paint()
          ..shader = RadialGradient(colors: [
            Colors.white.withOpacity(.55 * on),
            const Color(0xFF8FBFC2).withOpacity(0),
          ]).createShader(
              Rect.fromCircle(center: pts[i], radius: r * 2.2)),
      );
      // 核心
      canvas.drawCircle(pts[i], r * .62,
          Paint()..color = const Color(0xFF2B4649).withOpacity(.92 * on));

      // 最亮那颗加一点十字星芒
      if (_mag[i] >= 1.0) {
        final tw = r * (2.4 + 0.5 * (1 - on));
        final p = Paint()
          ..color = Colors.white.withOpacity(.6 * on)
          ..strokeWidth = 0.7
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(pts[i].translate(-tw, 0),
            pts[i].translate(tw, 0), p);
        canvas.drawLine(pts[i].translate(0, -tw),
            pts[i].translate(0, tw), p);
      }
    }
  }

  @override
  bool shouldRepaint(DashConstellation old) => old.t != t;
}
