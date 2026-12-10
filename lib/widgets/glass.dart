/// 玻璃态组件与动态背景
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import '../core/theme.dart';

/// 点阵波浪背景：柔软纱幔式起伏（青灰基调）
class MeshWavesBackground extends StatelessWidget {
  final Widget child;
  final bool dark;
  final String accent;
  const MeshWavesBackground({
    super.key, required this.child, this.dark = false, this.accent = 'cyan',
  });

  // 哑光金属：低饱和 + 三段明暗（像拉丝面板反光）
  static const _palettes = <String, List<Color>>{
    'cyan': [Color(0xFFF3F7F7), Color(0xFFE3EDED), Color(0xFFD6E4E5), Color(0xFFEFF4F3)],
    'ink':  [Color(0xFFF4F5F5), Color(0xFFE6E8E9), Color(0xFFD8DCDE), Color(0xFFF0F2F2)],
    'moss': [Color(0xFFF4F7F3), Color(0xFFE6EEE4), Color(0xFFD9E5D7), Color(0xFFF0F5EE)],
    'clay': [Color(0xFFF8F5F2), Color(0xFFEDE4DC), Color(0xFFE1D6CC), Color(0xFFF5EFE9)],
    'sand': [Color(0xFFF7F6F3), Color(0xFFECE9E2), Color(0xFFE0DCD2), Color(0xFFF3F1EB)],
  };

  static const _darkPalettes = <String, List<Color>>{
    'cyan': [Color(0xFF253233), Color(0xFF1B2829), Color(0xFF223030), Color(0xFF1A2627)],
    'ink':  [Color(0xFF2A2E2F), Color(0xFF1F2324), Color(0xFF262B2C), Color(0xFF1D2122)],
    'moss': [Color(0xFF26302A), Color(0xFF1B241F), Color(0xFF232D27), Color(0xFF1A231E)],
    'clay': [Color(0xFF2F2925), Color(0xFF241F1B), Color(0xFF2A2420), Color(0xFF211C19)],
    'sand': [Color(0xFF2C2B27), Color(0xFF21201D), Color(0xFF282722), Color(0xFF1E1D1A)],
  };

  @override
  Widget build(BuildContext context) {
    final colors = (dark ? _darkPalettes : _palettes)[accent]
        ?? (dark ? _darkPalettes['cyan']! : _palettes['cyan']!);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
          stops: const [0.0, 0.36, 0.72, 1.0],
        ),
      ),
      child: Stack(children: [
        // 金属高光带（哑光：低透明度、大范围）
        Positioned(
          top: -160, left: -60, right: -60,
          child: Container(
            height: 340,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white.withOpacity(dark ? .05 : .55),
                  Colors.white.withOpacity(0),
                ],
              ),
            ),
          ),
        ),
        // 底部暗角，增加"金属板"的体积感
        Positioned(
          bottom: 0, left: 0, right: 0,
          child: Container(
            height: 260,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  const Color(0xFF5E8A8D).withOpacity(dark ? .10 : .07),
                  Colors.transparent,
                ],
              ),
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
  final VoidCallback? onLongPress;
  const GlassCard({
    super.key, required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = AppRadius.card,
    this.blur = 12,
    this.tint,
    this.onTap,
    this.onLongPress,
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
    if (onTap == null && onLongPress == null) return body;
    return GestureDetector(
        onTap: onTap,
        onLongPress: onLongPress,
        behavior: HitTestBehavior.opaque,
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
