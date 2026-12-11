/// 手绘画板：高精度笔迹 + 多画笔 + 橡皮 + 纸纹 + 侧边工具栏 + 导出
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../core/api.dart';
import '../core/session.dart';
import '../core/theme.dart';

enum BrushKind { pen, pencil, marker, ink }

class Stroke {
  final List<Offset> pts;
  final Color color;
  final double width;
  final BrushKind kind;
  final bool eraser;
  Stroke(this.pts, this.color, this.width, this.kind, this.eraser);
}

const paperNames = ['白纸', '方格', '点阵', '牛皮', '蓝图', '米黄'];
const paletteColors = <Color>[
  Color(0xFF1A1A1A), Color(0xFF4A4A4A), Color(0xFF8A8A8A), Color(0xFFD9D9D9),
  Color(0xFFC0392B), Color(0xFFE74C3C), Color(0xFFE67E22), Color(0xFFF1C40F),
  Color(0xFF7F8C4A), Color(0xFF2E7D4F), Color(0xFF16A085), Color(0xFF1ABC9C),
  Color(0xFF2980B9), Color(0xFF4A6FA5), Color(0xFF5B6ABF), Color(0xFF8E44AD),
  Color(0xFFB05B8A), Color(0xFFC0455E), Color(0xFF8A6A55), Color(0xFF5E8A8D),
  Color(0xFF2C3E50), Color(0xFF7F6A4A), Color(0xFFD9C9A8), Color(0xFFFFFFFF),
];

class DrawPage extends StatefulWidget {
  const DrawPage({super.key});
  @override
  State<DrawPage> createState() => _DrawPageState();
}

class _DrawPageState extends State<DrawPage> {
  final _key = GlobalKey();
  final List<Stroke> _strokes = [];
  Stroke? _current;

  Color _color = const Color(0xFF1A1A1A);
  double _width = 4;
  BrushKind _kind = BrushKind.pen;
  bool _eraser = false;
  int _paper = 0;
  bool _saving = false;

  Offset? _last;

  void _start(Offset p) {
    setState(() {
      _current = Stroke([p], _color, _width, _kind, _eraser);
      _strokes.add(_current!);
      _last = p;
    });
  }

  void _move(Offset p) {
    final cur = _current;
    if (cur == null) return;
    // 高精度：把两点之间插值（距离 > 2px 时补点），避免快速划动出现折线
    final last = cur.pts.isEmpty ? p : cur.pts.last;
    final d = (p - last).distance;
    if (d > 2) {
      final n = (d / 2).ceil();
      for (var i = 1; i <= n; i++) {
        cur.pts.add(Offset.lerp(last, p, i / n)!);
      }
    } else {
      cur.pts.add(p);
    }
    _last = p;
    setState(() {});
  }

  void _end() {
    _current = null;
    _last = null;
  }

  void _undo() {
    if (_strokes.isEmpty) return;
    setState(() => _strokes.removeLast());
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final boundary = _key.currentContext!.findRenderObject()
          as RenderRepaintBoundary;
      final img = await boundary.toImage(pixelRatio: 2.5);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      final me = SessionScope.of(context).name ?? '访客';
      final tmp = File('${Directory.systemTemp.path}/draw_'
          '${DateTime.now().millisecondsSinceEpoch}.png');
      await tmp.writeAsBytes(bytes!.buffer.asUint8List());
      final url = await ApiClient.uploadMedia(tmp, me);
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('已保存到媒体：$url'),
          duration: const Duration(seconds: 4)));
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('保存失败：$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('画板'),
        actions: [
          IconButton(
            tooltip: '撤销',
            icon: const Icon(Icons.undo, size: 20),
            onPressed: _undo,
          ),
          IconButton(
            tooltip: '清空',
            icon: const Icon(Icons.delete_outline, size: 20),
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (d) => AlertDialog(
                  content: const Text('清空整张画？'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(d, false),
                        child: const Text('取消')),
                    FilledButton(onPressed: () => Navigator.pop(d, true),
                        child: const Text('清空')),
                  ],
                ),
              );
              if (ok == true) setState(() => _strokes.clear());
            },
          ),
          IconButton(
            tooltip: '工具栏',
            icon: const Icon(Icons.tune, size: 20),
            onPressed: () => _openTools(context),
          ),
        ],
      ),
      body: Column(children: [
        // 顶部状态
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(children: [
            Container(
              width: 22, height: 22,
              decoration: BoxDecoration(
                color: _eraser ? Colors.white : _color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.black.withOpacity(.15)),
              ),
            ),
            const SizedBox(width: 10),
            Text('${_kind.name} · ${_width.toInt()}px · ${paperNames[_paper]}',
                style: AppText.meta),
            const Spacer(),
            Text('${_strokes.length} 笔', style: AppText.meta),
          ]),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: RepaintBoundary(
                key: _key,
                child: Container(
                  color: _paperColor(_paper),
                  child: Stack(children: [
                    Positioned.fill(
                      child: CustomPaint(painter: _PaperPainter(_paper)),
                    ),
                    Positioned.fill(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onPanStart: (d) => _start(d.localPosition),
                        onPanUpdate: (d) => _move(d.localPosition),
                        onPanEnd: (_) => _end(),
                        onTapDown: (d) => _start(d.localPosition),
                        onTapUp: (_) => _end(),
                        child: CustomPaint(
                          painter: _StrokePainter(
                              _strokes, _paperColor(_paper)),
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
        // 底部：保存
        Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16,
              12 + MediaQuery.of(context).padding.bottom),
          child: Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _openTools(context),
                icon: const Icon(Icons.palette_outlined, size: 17),
                label: const Text('画笔与颜色'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(width: 15, height: 15,
                        child: CircularProgressIndicator(strokeWidth: 2,
                            color: Colors.white))
                    : const Icon(Icons.save_alt, size: 17),
                label: Text(_saving ? '导出中…' : '导出到媒体'),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  Color _paperColor(int i) {
    switch (i) {
      case 3: return const Color(0xFFE8DCC8);
      case 4: return const Color(0xFFDDE9F0);
      case 5: return const Color(0xFFF6F1E4);
      default: return const Color(0xFFFDFDFB);
    }
  }

  void _openTools(BuildContext ctx) {
    showModalBottomSheet<void>(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFF7FAFA),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => StatefulBuilder(
        builder: (c, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(18, 14, 18,
              18 + MediaQuery.of(c).padding.bottom),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(child: Container(width: 40, height: 4,
                    decoration: BoxDecoration(color: Colors.black12,
                        borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 14),
                _label('画笔'),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  _chip('钢笔', _kind == BrushKind.pen && !_eraser, () {
                    setSheet(() {}); setState(() {
                      _kind = BrushKind.pen; _eraser = false;
                    });
                  }),
                  _chip('铅笔', _kind == BrushKind.pencil && !_eraser, () {
                    setState(() { _kind = BrushKind.pencil; _eraser = false; });
                    setSheet(() {});
                  }),
                  _chip('马克', _kind == BrushKind.marker && !_eraser, () {
                    setState(() { _kind = BrushKind.marker; _eraser = false; });
                    setSheet(() {});
                  }),
                  _chip('墨线', _kind == BrushKind.ink && !_eraser, () {
                    setState(() { _kind = BrushKind.ink; _eraser = false; });
                    setSheet(() {});
                  }),
                  _chip('橡皮', _eraser, () {
                    setState(() => _eraser = true);
                    setSheet(() {});
                  }),
                ]),
                const SizedBox(height: 16),
                _label('粗细'),
                Row(children: [2.0, 4.0, 8.0, 16.0, 28.0].map((w) {
                  final on = _width == w;
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: GestureDetector(
                      onTap: () { setState(() => _width = w); setSheet(() {}); },
                      child: Container(
                        width: 38, height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: on ? const Color(0xFF3E6669)
                                    : Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: Colors.black.withOpacity(.08)),
                        ),
                        child: Container(
                          width: w, height: w,
                          decoration: BoxDecoration(
                            color: on ? Colors.white : Colors.black87,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList()),
                const SizedBox(height: 16),
                _label('颜色'),
                Wrap(spacing: 10, runSpacing: 10, children:
                  paletteColors.map((col) {
                    final on = _color == col && !_eraser;
                    return GestureDetector(
                      onTap: () {
                        setState(() { _color = col; _eraser = false; });
                        setSheet(() {});
                      },
                      child: Container(
                        width: 30, height: 30,
                        decoration: BoxDecoration(
                          color: col,
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: on ? const Color(0xFF3E6669)
                                        : Colors.black.withOpacity(.12),
                              width: on ? 2.5 : 1),
                        ),
                      ),
                    );
                  }).toList()),
                const SizedBox(height: 16),
                _label('纸纹'),
                Wrap(spacing: 8, runSpacing: 8, children:
                  List.generate(paperNames.length, (i) =>
                    _chip(paperNames[i], _paper == i, () {
                      setState(() => _paper = i);
                      setSheet(() {});
                    }))),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(t, style: const TextStyle(fontSize: 12,
            fontWeight: FontWeight.w600, letterSpacing: .5)),
      );

  Widget _chip(String t, bool on, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: on ? const Color(0xFF3E6669) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: on
                ? const Color(0xFF3E6669) : Colors.black.withOpacity(.07)),
          ),
          child: Text(t, style: TextStyle(fontSize: 12.5,
              color: on ? Colors.white : AppColor.inkSoft)),
        ),
      );
}

/// 纸纹
class _PaperPainter extends CustomPainter {
  final int paper;
  _PaperPainter(this.paper);

  @override
  void paint(Canvas canvas, Size size) {
    if (paper == 0) return;
    final p = Paint()
      ..color = Colors.black.withOpacity(paper == 4 ? .08 : .06)
      ..strokeWidth = 0.7;
    switch (paper) {
      case 1: // 方格
        const g = 28.0;
        for (double x = 0; x < size.width; x += g) {
          canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
        }
        for (double y = 0; y < size.height; y += g) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
        }
        break;
      case 2: // 点阵
        const g = 26.0;
        for (double x = 0; x < size.width; x += g) {
          for (double y = 0; y < size.height; y += g) {
            canvas.drawCircle(Offset(x, y), 1.1, p);
          }
        }
        break;
      case 3: // 牛皮（横向纤维）
        for (double y = 0; y < size.height; y += 6) {
          p.color = Colors.black.withOpacity(0.012 + (y % 18 == 0 ? .01 : 0));
          canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
        }
        break;
      case 4: // 蓝图（细格）
        const g = 18.0;
        for (double x = 0; x < size.width; x += g) {
          canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
        }
        for (double y = 0; y < size.height; y += g) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
        }
        break;
      case 5: // 米黄（细微颗粒）
        for (double y = 0; y < size.height; y += 4) {
          for (double x = (y % 8 == 0 ? 0 : 2); x < size.width; x += 8) {
            canvas.drawCircle(Offset(x, y), 0.5,
                Paint()..color = Colors.brown.withOpacity(.05));
          }
        }
        break;
    }
  }

  @override
  bool shouldRepaint(_PaperPainter old) => old.paper != paper;
}

/// 笔迹
class _StrokePainter extends CustomPainter {
  final List<Stroke> strokes;
  final Color paper;
  _StrokePainter(this.strokes, this.paper);

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in strokes) {
      if (s.pts.isEmpty) continue;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      if (s.eraser) {
        paint.color = paper;
        paint.strokeWidth = s.width * 2.2;
        paint.blendMode = BlendMode.srcOver;
      } else {
        switch (s.kind) {
          case BrushKind.pen:
            paint.color = s.color;
            paint.strokeWidth = s.width;
            break;
          case BrushKind.pencil:
            paint.color = s.color.withOpacity(.55);
            paint.strokeWidth = s.width * .8;
            break;
          case BrushKind.marker:
            paint.color = s.color.withOpacity(.35);
            paint.strokeWidth = s.width * 2.2;
            paint.blendMode = BlendMode.multiply;
            break;
          case BrushKind.ink:
            paint.color = s.color;
            paint.strokeWidth = s.width * 1.5;
            break;
        }
      }

      if (s.pts.length == 1) {
        canvas.drawCircle(s.pts.first, paint.strokeWidth / 2,
            Paint()..color = paint.color);
        continue;
      }
      // 用二次贝塞尔平滑，避免折线感
      final path = Path()..moveTo(s.pts.first.dx, s.pts.first.dy);
      for (var i = 1; i < s.pts.length - 1; i++) {
        final mid = Offset(
          (s.pts[i].dx + s.pts[i + 1].dx) / 2,
          (s.pts[i].dy + s.pts[i + 1].dy) / 2,
        );
        path.quadraticBezierTo(s.pts[i].dx, s.pts[i].dy, mid.dx, mid.dy);
      }
      final last = s.pts.last;
      path.lineTo(last.dx, last.dy);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_StrokePainter old) => true;
}
