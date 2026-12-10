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
