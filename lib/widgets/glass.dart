/// 玻璃态组件与动态背景
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import '../core/theme.dart';

/// 点阵波浪背景：柔软纱幔式起伏（青灰基调）
class MeshWavesBackground extends StatefulWidget {
  final Widget child;
  final bool dark;
  const MeshWavesBackground({super.key, required this.child, this.dark = false});

  @override
  State<MeshWavesBackground> createState() => _MeshWavesBackgroundState();
}

class _MeshWavesBackgroundState extends State<MeshWavesBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(seconds: 22))..repeat();
  // 只在值变化超过阈值时重建，减少无谓重绘
  double _last = -1;

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      // 兜底底色：即使绘制层异常也不会出现全黑
      Positioned.fill(
        child: ColoredBox(
          color: widget.dark
              ? const Color(0xFF1E2A2B)
              : const Color(0xFFF1F5F5),
        ),
      ),
      Positioned.fill(
        child: AnimatedBuilder(
          animation: _c,
          builder: (c, _) {
            final v = _c.value;
            if ((v - _last).abs() < 0.004) {
              return const SizedBox.shrink();
            }
            _last = v;
            return RepaintBoundary(
              child: CustomPaint(
                painter: _MeshPainter(v, widget.dark),
                isComplex: true,
                willChange: true,
              ),
            );
          },
        ),
      ),
      Positioned.fill(child: widget.child),
    ]);
  }
}

class _MeshPainter extends CustomPainter {
  final double t;
  final bool dark;
  _MeshPainter(this.t, this.dark);

  // 每一块：中心、半径、颜色、透明度、相位
  static const _blobs = [
    (0.22, 0.18, 0.70, Color(0xFF8FBFC2), 0.52, 0.0),
    (0.78, 0.28, 0.64, Color(0xFFA6C9C6), 0.46, 1.4),
    (0.50, 0.55, 0.78, Color(0xFFB9D2D0), 0.42, 2.7),
    (0.18, 0.82, 0.62, Color(0xFF9CC2C1), 0.40, 4.1),
    (0.86, 0.80, 0.58, Color(0xFFAED0CD), 0.38, 5.3),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;

    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: dark
              ? const [Color(0xFF1E2A2B), Color(0xFF253233), Color(0xFF1B2627)]
              : const [Color(0xFFF2F6F6), Color(0xFFE3EDED), Color(0xFFF7F9F8)],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    final phase = t * math.pi * 2;

    for (var i = 0; i < _blobs.length; i++) {
      final b = _blobs[i];
      final cx = w * (b.$1 + 0.085 * math.sin(phase * 0.28 + b.$6));
      final cy = h * (b.$2 + 0.065 * math.cos(phase * 0.22 + b.$6 * 1.3));
      final r = math.max(w, h) * b.$3;

      // 不规则轮廓：半径按角度做三组正弦扰动
      final path = Path();
      const steps = 72;
      for (var k = 0; k <= steps; k++) {
        final a = k / steps * math.pi * 2;
        final wob =
            1 +
            0.16 * math.sin(a * 3 + phase * 0.5 + b.$6) +
            0.09 * math.sin(a * 5 - phase * 0.35 + b.$6 * 2) +
            0.05 * math.cos(a * 7 + phase * 0.7);
        final x = cx + math.cos(a) * r * wob * 1.22;
        final y = cy + math.sin(a) * r * wob * 0.72;
        if (k == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      path.close();

      // 玻璃质：内浓外透 + 边缘半透明
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            b.$4.withOpacity(b.$5),
            b.$4.withOpacity(b.$5 * 0.55),
            b.$4.withOpacity(b.$5 * 0.18),
            b.$4.withOpacity(0),
          ],
          stops: const [0, .42, .78, 1],
        ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r * 1.3));

      paint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 28);
      canvas.drawPath(path, paint);

      // 边缘高光：一条极淡的描边，像玻璃反光
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = Colors.white.withOpacity(0.32),
      );
    }
  }

  @override
  bool shouldRepaint(_MeshPainter old) => old.t != t || old.dark != dark;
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
  final Map<int, int> badges;
  const GlassNavBar({super.key, required this.index, required this.onSelect,
      this.badges = const {}});

  static const _items = [
    (Icons.home_outlined, Icons.home, '首页'),
    (Icons.grid_view_outlined, Icons.grid_view, '板块'),
    (Icons.forum_outlined, Icons.forum, '消息'),
    (Icons.auto_awesome_outlined, Icons.auto_awesome, '助手'),
    (Icons.person_outline, Icons.person, '我的'),
  ];

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          padding: EdgeInsets.fromLTRB(10, 6, 10, 6 + bottom * .5),
          decoration: BoxDecoration(
            color: dark
                ? const Color(0xFF16201F).withOpacity(.82)
                : Colors.white.withOpacity(.72),
            border: Border(
              top: BorderSide(
                color: dark ? Colors.white10 : Colors.white.withOpacity(.9),
              ),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(_items.length, (i) {
              final on = i == index;
              final it = _items[i];
              final n = badges[i] ?? 0;
              final activeColor = dark
                  ? const Color(0xFF9FC4C6)
                  : const Color(0xFF2E4E50);
              final idleColor = dark
                  ? const Color(0xFF7E9497)
                  : const Color(0xFF8AA0A2);

              return Expanded(
                child: InkWell(
                  onTap: () => onSelect(i),
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    height: 50,
                    child: Stack(
                      alignment: Alignment.center,
                      clipBehavior: Clip.none,
                      children: [
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(on ? it.$2 : it.$1,
                                size: 22,
                                color: on ? activeColor : idleColor),
                            const SizedBox(height: 3),
                            Text(
                              it.$3,
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 10,
                                height: 1.1,
                                fontWeight:
                                    on ? FontWeight.w600 : FontWeight.w400,
                                color: on ? activeColor : idleColor,
                              ),
                            ),
                          ],
                        ),
                        if (n > 0)
                          Positioned(
                            top: 2,
                            right: 14,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 4, vertical: 1),
                              constraints: const BoxConstraints(minWidth: 15),
                              decoration: BoxDecoration(
                                color: const Color(0xFFC0392B),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                n > 99 ? '99+' : '$n',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 9,
                                  height: 1.2,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
