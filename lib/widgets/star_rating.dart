/// 五星评分：支持半星显示与点选
import 'package:flutter/material.dart';

class StarRating extends StatelessWidget {
  final double value;       // 0~5，可为 .5
  final double size;
  final ValueChanged<double>? onChanged;  // 不为空则可点选（半星步进）

  const StarRating({super.key, required this.value, this.size = 16,
      this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 1; i <= 5; i++)
        GestureDetector(
          onTap: onChanged == null
              ? null
              : () {
                  // 点左半边 = 半星，右半边 = 整星
                  final box = context.findRenderObject();
                  onChanged!(i.toDouble());
                },
          onLongPress: onChanged == null
              ? null
              : () => onChanged!(i - 0.5),
          child: Icon(
            value >= i
                ? Icons.star
                : (value >= i - 0.5 ? Icons.star_half : Icons.star_border),
            size: size,
            color: const Color(0xFFD9A02B),
          ),
        ),
    ]);
  }
}

/// 可点半星的行（左右半边分别代表半星/整星）
class HalfStarPicker extends StatelessWidget {
  final double value;
  final ValueChanged<double> onChanged;
  final double size;
  const HalfStarPicker({super.key, required this.value,
      required this.onChanged, this.size = 26});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 1; i <= 5; i++)
        SizedBox(
          width: size,
          height: size,
          child: GestureDetector(
            onTapDown: (d) {
              final half = d.localPosition.dx < size / 2;
              onChanged(half ? i - 0.5 : i.toDouble());
            },
            child: Icon(
              value >= i
                  ? Icons.star
                  : (value >= i - 0.5 ? Icons.star_half : Icons.star_border),
              size: size,
              color: const Color(0xFFD9A02B),
            ),
          ),
        ),
    ]);
  }
}
