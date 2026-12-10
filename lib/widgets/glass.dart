/// 玻璃态组件与动态背景
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import '../core/theme.dart';

/// 点阵波浪背景：柔软纱幔式起伏（青灰基调）
class MeshWavesBackground extends StatelessWidget {
  final Widget child;
  final bool dark;
  const MeshWavesBackground({super.key, required this.child, this.dark = false});

  // 静态青灰渐变（无动画 → 不闪烁、不卡顿）
  static const _light = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFF4F8F8),
      Color(0xFFE6EFEF),
      Color(0xFFDEE9EA),
      Color(0xFFF1F6F5),
    ],
    stops: [0.0, 0.42, 0.74, 1.0],
  );

  static const _darkG = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF223031),
      Color(0xFF1C2A2B),
      Color(0xFF253435),
      Color(0xFF1B2829),
    ],
    stops: [0.0, 0.42, 0.74, 1.0],
  );

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(gradient: dark ? _darkG : _light),
      child: Stack(children: [
        // 一层柔光，让它有"玻璃底"的层次（静态，不耗性能）
        Positioned(
          top: -120, left: -80,
          child: Container(
            width: 320, height: 320,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [
                const Color(0xFF9FC7C9).withOpacity(dark ? .18 : .28),
                const Color(0xFF9FC7C9).withOpacity(0),
              ]),
            ),
          ),
        ),
        Positioned(
          bottom: -140, right: -90,
          child: Container(
            width: 360, height: 360,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [
                const Color(0xFFB4D0CD).withOpacity(dark ? .16 : .24),
                const Color(0xFFB4D0CD).withOpacity(0),
              ]),
            ),
          ),
        ),
        Positioned.fill(child: child),
      ]),
    );
  }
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
    this.blur = 12,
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
            color: (tint ?? Colors.white).withOpacity(.55),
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
