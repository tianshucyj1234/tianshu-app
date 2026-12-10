/// 开屏动画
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
      vsync: this, duration: const Duration(milliseconds: 2600))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onDone();
    })..forward();

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Center(
          child: AnimatedBuilder(
            animation: _c,
            builder: (c, _) {
              final t = Curves.easeOutCubic.transform(_c.value);
              final titleIn = ((t - .18) / .55).clamp(0.0, 1.0);
              final subIn = ((t - .48) / .42).clamp(0.0, 1.0);
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 上方柔光：从中心扩散再收束
                  Opacity(
                    opacity: (0.95 * (1 - t * 0.25)).clamp(0.0, 1.0),
                    child: Container(
                      width: 150 + 130 * t, height: 150 + 130 * t,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(colors: [
                          const Color(0xFFBFE0E1).withOpacity(.92),
                          const Color(0xFFBFE0E1).withOpacity(.35),
                          const Color(0xFFBFE0E1).withOpacity(0),
                        ]),
                      ),
                    ),
                  ),
                  Transform.translate(
                    offset: Offset(0, 26 * (1 - titleIn)),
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
