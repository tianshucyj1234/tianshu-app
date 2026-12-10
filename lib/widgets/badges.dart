/// 称号气泡与勋章浮雕
import 'dart:ui';
import 'package:flutter/material.dart';
import '../core/theme.dart';

/// 称号：不同颜色的玻璃态气泡 + 装饰描边
class TitleChip extends StatelessWidget {
  final String title;
  final bool large;
  const TitleChip({super.key, required this.title, this.large = false});

  static const _palettes = <String, List<Color>>{
    'founder': [Color(0xFFB08D3E), Color(0xFFF0E0B8)],   // 创始 · 金
    'admin':   [Color(0xFF2E7D4F), Color(0xFFCDEBD9)],   // 管理 · 青绿
    'scholar': [Color(0xFF4A6FA5), Color(0xFFD3E1F5)],   // 学者 · 蓝
    'artist':  [Color(0xFF8B5E9E), Color(0xFFE6D6F0)],   // 创作者 · 紫
    'newbie':  [Color(0xFF6E8789), Color(0xFFE2ECEC)],   // 新人 · 青灰
    'legend':  [Color(0xFFC0392B), Color(0xFFF6D8D4)],   // 传说 · 赤
  };

  static const _names = <String, String>{
    'founder': '创始者', 'admin': '管理员', 'scholar': '学者',
    'artist': '创作者', 'newbie': '新来者', 'legend': '传说',
  };

  @override
  Widget build(BuildContext context) {
    final p = _palettes[title] ?? _palettes['newbie']!;
    final label = _names[title] ?? title;
    final fg = p[0], bg = p[1];
    return ClipRRect(
      borderRadius: BorderRadius.circular(large ? 12 : 9),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: EdgeInsets.symmetric(
              horizontal: large ? 12 : 9, vertical: large ? 6 : 3.5),
          decoration: BoxDecoration(
            color: bg.withOpacity(.45),
            borderRadius: BorderRadius.circular(large ? 12 : 9),
            border: Border.all(color: fg.withOpacity(.45), width: 1),
            boxShadow: [
              BoxShadow(color: fg.withOpacity(.12),
                  blurRadius: 12, offset: const Offset(0, 3)),
            ],
          ),
          child: Text(label,
              style: TextStyle(
                  fontSize: large ? 13 : 10.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: .4,
                  color: fg)),
        ),
      ),
    );
  }
}

/// 勋章：浮雕质感圆牌
class MedalBadge extends StatelessWidget {
  final String id;
  final String label;
  final double size;
  const MedalBadge({super.key, required this.id, required this.label,
      this.size = 46});

  static const _icons = <String, (IconData, Color)>{
    'first':   (Icons.edit_outlined, Color(0xFFB08D3E)),
    'ten':     (Icons.layers_outlined, Color(0xFF4A6FA5)),
    'hundred': (Icons.military_tech_outlined, Color(0xFFC0392B)),
    'gold':    (Icons.favorite_outline, Color(0xFFC0455E)),
    'explore': (Icons.explore_outlined, Color(0xFF2E7D4F)),
    'media':   (Icons.image_outlined, Color(0xFF8B5E9E)),
    'social':  (Icons.people_outline, Color(0xFF3E7D8C)),
    'chat':    (Icons.chat_bubble_outline, Color(0xFF6E8789)),
  };

  @override
  Widget build(BuildContext context) {
    final it = _icons[id] ?? (Icons.star_outline, AppColor.gold);
    final color = it.$2;
    return Tooltip(
      message: label,
      child: Container(
        width: size, height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            center: const Alignment(-0.3, -0.4),
            colors: [
              Colors.white,
              color.withOpacity(.16),
              color.withOpacity(.30),
            ],
            stops: const [0, .55, 1],
          ),
          border: Border.all(color: color.withOpacity(.34), width: 1.2),
          boxShadow: [
            // 外阴影 + 内高光 = 浮雕
            BoxShadow(color: color.withOpacity(.22),
                blurRadius: 10, offset: const Offset(0, 4)),
            BoxShadow(color: Colors.white.withOpacity(.8),
                blurRadius: 4, offset: const Offset(0, -1)),
          ],
        ),
        child: Icon(it.$1, size: size * .46, color: color.withOpacity(.9)),
      ),
    );
  }
}

/// 勋章行
class MedalRow extends StatelessWidget {
  final List<String> ids;
  const MedalRow({super.key, required this.ids});

  static const _labels = <String, String>{
    'first': '初次发帖', 'ten': '十篇帖', 'hundred': '百篇帖',
    'gold': '人气作者', 'explore': '四处探索', 'media': '媒体达人',
    'social': '社交达人', 'chat': '健谈者',
  };

  @override
  Widget build(BuildContext context) {
    if (ids.isEmpty) {
      return Text('还没有勋章',
          style: TextStyle(fontSize: 12,
              color: Colors.black.withOpacity(0.3)));
    }
    return Wrap(spacing: 10, runSpacing: 10, children: ids
        .map((id) => MedalBadge(id: id, label: _labels[id] ?? id))
        .toList());
  }
}
