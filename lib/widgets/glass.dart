import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import '../core/theme.dart';

/// 点阵波浪背景：柔软纱幔式起伏（青灰基调）
class MeshWavesBackground extends StatefulWidget {
  final Widget child;
  const MeshWavesBackground({super.key, required this.child});

  @override
  State<MeshWavesBackground> createState() => _MeshWavesBackgroundState();
}

class _MeshWavesBackgroundState extends State<MeshWavesBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(seconds: 18))..repeat();

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      Positioned.fill(
        child: AnimatedBuilder(
          animation: _c,
          builder: (c, _) => CustomPaint(
            painter: _MeshPainter(_c.value),
          ),
        ),
      ),
      Positioned.fill(child: widget.child),
    ]);
  }
}

class _MeshPainter extends CustomPainter {
  final double t;
  _MeshPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;

    // ① 青灰渐变底
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFEAF2F2),
            Color(0xFFDDE9EA),
            Color(0xFFF1F6F5),
          ],
          stops: [0, .55, 1],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    final phase = t * math.pi * 2;

    // ② 两团缓慢游走的柔光（像纱在飘）
    for (var i = 0; i < 2; i++) {
      final cx = w * (.30 + .25 * math.sin(phase * .35 + i * 2.1));
      final cy = h * (.35 + .22 * math.cos(phase * .28 + i * 1.6));
      final r = math.max(w, h) * (.42 + .06 * i);
      canvas.drawCircle(
        Offset(cx, cy), r,
        Paint()
          ..shader = RadialGradient(colors: [
            const Color(0xFF9FC4C6).withOpacity(i == 0 ? .22 : .16),
            const Color(0xFF9FC4C6).withOpacity(0),
          ]).createShader(Rect.fromCircle(
              center: Offset(cx, cy), radius: r)),
      );
    }

    // ③ 网格点阵（两层，错相，柔和起伏）
    _dots(canvas, w, h, phase, gap: 26, alpha: .30, seed: 0, amp: 3.4);
    _dots(canvas, w, h, phase + 1.7, gap: 52, alpha: .16, seed: 9, amp: 2.2);
  }

  void _dots(Canvas canvas, double w, double h, double phase,
      {required double gap, required double alpha,
       required int seed, required double amp}) {
    final paint = Paint()..color = const Color(0xFF6C9295).withOpacity(alpha);
    for (double y = -gap; y < h + gap; y += gap) {
      for (double x = -gap; x < w + gap; x += gap) {
        final nx = x / w, ny = y / h;
        final wave =
            math.sin(nx * 4.6 + phase + seed) * amp +
            math.cos(ny * 3.8 - phase * .82 + seed) * amp * .8 +
            math.sin((nx + ny) * 2.9 + phase * .55) * amp * .5;
        final dx = x + wave;
        final dy = y + wave * .62;
        final r = 0.9 + (math.sin(nx * 6.5 + phase) + 1) * .42;
        canvas.drawCircle(Offset(dx, dy), r, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_MeshPainter old) => old.t != t;
}

/// 玻璃态容器
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final double blur;
  final Color? tint;
  final VoidCallback? onTap;
  const GlassCard({
    super.key, required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = AppRadius.card,
    this.blur = 18,
    this.tint,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final body = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: (tint ?? Colors.white).withOpacity(.62),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: Colors.white.withOpacity(.55), width: 1),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF2C4A4D).withOpacity(.06),
                blurRadius: 24, offset: const Offset(0, 8)),
            ],
          ),
          child: child,
        ),
      ),
    );
    if (onTap == null) return body;
    return GestureDetector(onTap: onTap, behavior: HitTestBehavior.opaque,
        child: body);
  }
}

/// 玻璃态气泡
class GlassBubble extends StatelessWidget {
  final String text;
  final bool mine;
  const GlassBubble({super.key, required this.text, this.mine = false});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
          decoration: BoxDecoration(
            color: mine
                ? const Color(0xFF3E6669).withOpacity(.86)
                : Colors.white.withOpacity(.66),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: mine
                  ? Colors.white.withOpacity(.12)
                  : Colors.white.withOpacity(.7)),
          ),
          child: Text(text,
              style: TextStyle(fontSize: 14.5, height: 1.6,
                  color: mine ? Colors.white : AppColor.ink)),
        ),
      ),
    );
  }
}

/// 玻璃态底部导航
class GlassNavBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onSelect;
  const GlassNavBar({super.key, required this.index, required this.onSelect});

  static const _items = [
    (Icons.home_outlined, Icons.home, '首页'),
    (Icons.grid_view_outlined, Icons.grid_view, '板块'),
    (Icons.forum_outlined, Icons.forum, '消息'),
    (Icons.auto_awesome_outlined, Icons.auto_awesome, 'Agent'),
    (Icons.person_outline, Icons.person, '我的'),
  ];

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          padding: EdgeInsets.fromLTRB(8, 8, 8, 8 + bottom * .4),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(.58),
            border: Border(
                top: BorderSide(color: Colors.white.withOpacity(.7))),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(_items.length, (i) {
              final on = i == index;
              final it = _items[i];
              return InkWell(
                onTap: () => onSelect(i),
                borderRadius: BorderRadius.circular(14),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  padding: EdgeInsets.symmetric(
                      horizontal: on ? 16 : 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: on
                        ? const Color(0xFF3E6669).withOpacity(.14)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(on ? it.$2 : it.$1, size: 21,
                        color: on
                            ? const Color(0xFF2E4E50)
                            : const Color(0xFF6E8789)),
                    const SizedBox(height: 3),
                    Text(it.$3,
                        style: TextStyle(fontSize: 10,
                            fontWeight: on ? FontWeight.w600 : FontWeight.w400,
                            color: on
                                ? const Color(0xFF2E4E50)
                                : const Color(0xFF7A9193))),
                  ]),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
