/// 手绘画板：高精度笔迹 + 多画笔 + 橡皮 + 纸纹 + 侧边工具栏 + 导出
import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../core/api.dart';
import '../core/session.dart';
import '../core/theme.dart';

enum BrushKind { pen, pencil, marker, ink, crayon, water, spray, neon, chalk, ball, stamp }

class Stroke {
  final List<Offset> pts;
  final Color color;
  final double width;
  final BrushKind kind;
  final bool eraser;
  final double opacity;
  final double grain;
  final int layer;
  Stroke(this.pts, this.color, this.width, this.kind, this.eraser,
      {this.opacity = 1.0, this.grain = 0.0, this.layer = 0});
}

class ColorFamily {
  final String name;
  final List<Color> shades;
  const ColorFamily(this.name, this.shades);
}

List<ColorFamily> _mkFamilies() {
  const bases = <String, double>{
    '灰': 0, '红': 0, '橙': 28, '黄': 52, '绿': 120,
    '青': 175, '蓝': 212, '紫': 268, '粉': 330, '棕': 24,
  };
  final out = <ColorFamily>[];
  for (final e in bases.entries) {
    if (e.key == '灰') {
      out.add(const ColorFamily('灰', [
        Color(0xFFF7F7F7), Color(0xFFE2E2E2), Color(0xFFC4C4C4),
        Color(0xFF9E9E9E), Color(0xFF787878), Color(0xFF525252),
        Color(0xFF2E2E2E), Color(0xFF0D0D0D),
      ]));
      continue;
    }
    final sat = e.key == '棕' ? 0.45 : 0.85;
    final shades = <Color>[];
    for (var i = 0; i < 8; i++) {
      final v = 0.98 - i * 0.115;
      final s2 = sat * (1.0 - i * 0.03);
      shades.add(HSVColor.fromAHSV(1, e.value, s2, v.clamp(0.12, 1.0))
          .toColor());
    }
    out.add(ColorFamily(e.key, shades));
  }
  return out;
}

final colorFamilies = _mkFamilies();

const paperNames = ['白纸', '方格', '点阵', '牛皮', '蓝图', '米黄'];
const paletteColors = <Color>[
  Color(0xFF1A1A1A), Color(0xFF4A4A4A), Color(0xFF8A8A8A), Color(0xFFD9D9D9),
  Color(0xFFC0392B), Color(0xFFE74C3C), Color(0xFFE67E22), Color(0xFFF1C40F),
  Color(0xFF7F8C4A), Color(0xFF2E7D4F), Color(0xFF16A085), Color(0xFF1ABC9C),
  Color(0xFF2980B9), Color(0xFF4A6FA5), Color(0xFF5B6ABF), Color(0xFF8E44AD),
  Color(0xFFB05B8A), Color(0xFFC0455E), Color(0xFF8A6A55), Color(0xFF5E8A8D),
  Color(0xFF2C3E50), Color(0xFF7F6A4A), Color(0xFFD9C9A8), Color(0xFFFFFFFF),
  // 灰阶补充
  Color(0xFF000000), Color(0xFF2B2B2B), Color(0xFF5C5C5C), Color(0xFFB0B0B0),
  Color(0xFFF2F2F2),
  // 红橙系
  Color(0xFF7B241C), Color(0xFFB03A2E), Color(0xFFE57373), Color(0xFFFFB3A0),
  // 黄棕系
  Color(0xFF9A7B4F), Color(0xFFD4A373), Color(0xFFFFE0A3), Color(0xFFB8860B),
  // 绿系
  Color(0xFF1E5631), Color(0xFF4C9A2A), Color(0xFF8FD14F), Color(0xFFC7E9B4),
  // 青系
  Color(0xFF0E5C63), Color(0xFF2E8B8B), Color(0xFF7FD1D1), Color(0xFFBDE8E8),
  // 蓝系
  Color(0xFF1B3A6B), Color(0xFF3A6EA5), Color(0xFF7EA8D9), Color(0xFFC5DBF0),
  // 紫粉系
  Color(0xFF4B2E83), Color(0xFF8E5BA6), Color(0xFFC9A0DC), Color(0xFFF3D1E6),
];

class DrawPage extends StatefulWidget {
  /// 不为空时：画完提交为接力板的一层
  final String? relayId;
  /// 已有的层（接力画：垫在底下显示）
  final List<String> baseLayers;
  /// 导出后自动返回 true（供活动/上传流程捕获）
  final bool autoBack;
  const DrawPage({super.key, this.relayId, this.baseLayers = const [],
      this.autoBack = false});
  @override
  State<DrawPage> createState() => _DrawPageState();
}

class _DrawPageState extends State<DrawPage> {
  final _key = GlobalKey();
  final List<Stroke> _strokes = [];
  Stroke? _current;

  Color _color = const Color(0xFF1A1A1A);
  double _width = 4;
  double _opacity = 1.0;
  double _grain = 0.0;   // 磨砂程度 0~1
  double _hue = 260;     // 0~360
  double _sat = 0.15;    // 0~1
  double _val = 0.15;    // 0~1
  bool _zoomMode = false;
  double _scale = 1.0;
  int _layer = 0;        // 当前图层
  final List<bool> _layerOn = <bool>[true];   // 动态，可无限加
  BrushKind _kind = BrushKind.pen;
  bool _eraser = false;
  int _paper = 0;
  bool _saving = false;

  Offset? _last;

  void _start(Offset p) {
    _filtered = p;
    setState(() {
      _current = Stroke([p], _color, _width, _kind, _eraser,
          opacity: _opacity, grain: _grain, layer: _layer);
      _strokes.add(_current!);
      _last = p;
    });
  }

  Offset? _filtered;

  /// 一阶低通：0.62 权重保留跟手，0.38 抑制抖动
  Offset _lowPass(Offset raw) {
    final prev = _filtered;
    if (prev == null) return raw;
    final v = Offset(
      prev.dx + (raw.dx - prev.dx) * 0.62,
      prev.dy + (raw.dy - prev.dy) * 0.62,
    );
    _filtered = v;
    return v;
  }

  void _move(Offset rawP) {
    final cur = _current;
    if (cur == null) return;
    final p = _lowPass(rawP);
    // 高精度：把两点之间插值（距离 > 2px 时补点），避免快速划动出现折线
    final last = cur.pts.isEmpty ? p : cur.pts.last;
    final d = (p - last).distance;
    if (d > 1) {
      final n = d.ceil();
      for (var i = 1; i <= n; i++) {
        cur.pts.add(Offset.lerp(last, p, i / n)!);
      }
    } else {
      cur.pts.add(p);
    }
    // 笔尾补原始点，保证跟手不留缝
    if ((rawP - p).distance > 0.5) cur.pts.add(rawP);
    _last = p;
    setState(() {});
  }

  void _end() {
    _current = null;
    _last = null;
    _filtered = null;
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

      // 接力模式：把这一层提交给接力板
      if (widget.relayId != null) {
        try {
          await ApiClient.post('/api/relay/${widget.relayId}/paint', {
            'name': me,
            'url': url,
          });
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('已提交这一层，轮到下一位了')));
          Navigator.of(context).pop(true);
          return;
        } catch (e) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('提交失败：$e')));
          return;
        }
      }

      // 写入本地作品存档
      try {
        final sp = await SharedPreferences.getInstance();
        final raw = sp.getString('my_works');
        final list = (raw == null || raw.isEmpty)
            ? <dynamic>[]
            : (jsonDecode(raw) as List);
        list.insert(0, {'url': url,
            'ts': DateTime.now().millisecondsSinceEpoch});
        await sp.setString('my_works', jsonEncode(list.take(60).toList()));
      } catch (_) {}

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('已保存到媒体：$url'),
          duration: const Duration(seconds: 2)));
      if (widget.autoBack) {
        Navigator.of(context).pop(true);
      }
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
            tooltip: _zoomMode ? '退出缩放' : '缩放画布',
            icon: Icon(_zoomMode ? Icons.zoom_out_map : Icons.zoom_in,
                size: 20),
            onPressed: () => setState(() => _zoomMode = !_zoomMode),
          ),
          IconButton(
            tooltip: '画笔与颜色',
            icon: SizedBox(
              width: 26, height: 26,
              child: Stack(clipBehavior: Clip.none, children: [
                const Positioned(
                  left: -2, bottom: -2,
                  child: Icon(Icons.palette, size: 20,
                      color: Color(0xFF3E6669)),
                ),
                Positioned(
                  right: -2, top: -3,
                  child: Transform.rotate(
                    angle: 0.6,
                    child: const Icon(Icons.brush, size: 15,
                        color: Color(0xFF1A1A1A)),
                  ),
                ),
              ]),
            ),
            onPressed: () => _openTools(context),
          ),
        ],
      ),
      body: Column(children: [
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
            Expanded(
              child: Text(
                  '第${_layer + 1}层 · ${_kind.name} · '
                  '${_width.toInt()}px · ${paperNames[_paper]}',
                  style: AppText.meta),
            ),
            Text('${_strokes.length} 笔', style: AppText.meta),
          ]),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(children: [
                // 接力：别人画的层，只显示、不可编辑、不参与导出
                ...widget.baseLayers.map((u) => Positioned.fill(
                      child: IgnorePointer(
                        child: Image.network(
                          ApiClient.mediaUrl(u),
                          fit: BoxFit.contain,
                          errorBuilder: (c, e, st) => const SizedBox.shrink(),
                        ),
                      ),
                    )),
                RepaintBoundary(
                  key: _key,
                  child: Container(
                    color: _paperColor(_paper),
                    child: Stack(children: [
                      Positioned.fill(
                        child: CustomPaint(painter: _PaperPainter(_paper)),
                      ),
                      Positioned.fill(
                        child: InteractiveViewer(
                          scaleEnabled: _zoomMode,
                          minScale: 1.0,
                          maxScale: 6.0,
                          child: Listener(
                            behavior: HitTestBehavior.opaque,
                            onPointerDown: (e) => _start(e.localPosition),
                            onPointerMove: (e) => _move(e.localPosition),
                            onPointerUp: (_) => _end(),
                            onPointerCancel: (_) => _end(),
                            child: CustomPaint(
                              painter: _StrokePainter(_strokes,
                                  _paperColor(_paper), _layerOn),
                            ),
                          ),
                        ),
                      ),
                    ]),
                  ),
                ),
                // 当前颜色气泡
                Positioned(
                  right: 10, top: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(.92),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(.10),
                            blurRadius: 8, offset: const Offset(0, 2)),
                      ],
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        width: 18, height: 18,
                        decoration: BoxDecoration(
                          color: _eraser ? Colors.white : _color,
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: Colors.black.withOpacity(.25)),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(_eraser ? '橡皮' : '#${_hex(_color)}',
                          style: const TextStyle(fontSize: 10.5,
                              fontFamily: 'monospace')),
                    ]),
                  ),
                ),
              ]),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
              16, 0, 16, 12 + MediaQuery.of(context).padding.bottom),
          child: Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  if (_strokes.isEmpty) return;
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (d) => AlertDialog(
                      content: const Text('清空整张画？'),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(d, false),
                            child: const Text('取消')),
                        FilledButton(
                            onPressed: () => Navigator.pop(d, true),
                            child: const Text('清空')),
                      ],
                    ),
                  );
                  if (ok == true) setState(() => _strokes.clear());
                },
                icon: const Icon(Icons.delete_outline, size: 17),
                label: const Text('清空'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(width: 15, height: 15,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.save_alt, size: 17),
                label: Text(_saving ? '导出中…' : '导出到媒体'),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  Size _svSize = const Size(200, 128);

  void _pickSV(Offset p, Size size) {
    final sat = (p.dx / size.width).clamp(0.0, 1.0);
    final val = 1.0 - (p.dy / size.height).clamp(0.0, 1.0);
    setState(() {
      _sat = sat;
      _val = val.clamp(0.02, 1.0);
      _color = HSVColor.fromAHSV(1, _hue, _sat, _val).toColor();
      _eraser = false;
    });
  }

  void _pickHue(double dy, double h) {
    setState(() {
      _hue = (dy / h).clamp(0.0, 0.999) * 360.0;
      _color = HSVColor.fromAHSV(1, _hue, _sat, _val).toColor();
      _eraser = false;
    });
  }

  String _hex(Color c) {
    final v = c.value.toRadixString(16).padLeft(8, '0');
    return v.substring(2).toUpperCase();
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
                  _chip('蜡笔', _kind == BrushKind.crayon && !_eraser, () {
                    setState(() { _kind = BrushKind.crayon; _eraser = false; });
                    setSheet(() {});
                  }),
                  _chip('水彩', _kind == BrushKind.water && !_eraser, () {
                    setState(() { _kind = BrushKind.water; _eraser = false; });
                    setSheet(() {});
                  }),
                  _chip('喷枪', _kind == BrushKind.spray && !_eraser, () {
                    setState(() { _kind = BrushKind.spray; _eraser = false; });
                    setSheet(() {});
                  }),
                  _chip('荧光', _kind == BrushKind.neon && !_eraser, () {
                    setState(() { _kind = BrushKind.neon; _eraser = false; });
                    setSheet(() {});
                  }),
                  _chip('粉笔', _kind == BrushKind.chalk && !_eraser, () {
                    setState(() { _kind = BrushKind.chalk; _eraser = false; });
                    setSheet(() {});
                  }),
                  _chip('圆珠笔', _kind == BrushKind.ball && !_eraser, () {
                    setState(() { _kind = BrushKind.ball; _eraser = false; });
                    setSheet(() {});
                  }),
                  _chip('印章', _kind == BrushKind.stamp && !_eraser, () {
                    setState(() { _kind = BrushKind.stamp; _eraser = false; });
                    setSheet(() {});
                  }),
                  _chip('橡皮', _eraser, () {
                    setState(() => _eraser = true);
                    setSheet(() {});
                  }),
                ]),
                const SizedBox(height: 16),
                _label('粗细  ${_width.toStringAsFixed(1)} px'),
                Slider(
                  value: _width, min: 1, max: 60,
                  divisions: 59,
                  activeColor: const Color(0xFF3E6669),
                  onChanged: (v) { setState(() => _width = v); setSheet(() {}); },
                ),
                _label('透明度  ${(_opacity * 100).round()}%'),
                Slider(
                  value: _opacity, min: 0.05, max: 1,
                  activeColor: const Color(0xFF3E6669),
                  onChanged: (v) { setState(() => _opacity = v); setSheet(() {}); },
                ),
                _label('磨砂感  ${(_grain * 100).round()}%'),
                Slider(
                  value: _grain, min: 0, max: 1,
                  activeColor: const Color(0xFF3E6669),
                  onChanged: (v) { setState(() => _grain = v); setSheet(() {}); },
                ),
                _label('取色  #${_hex(_color)}'),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  // 饱和度 × 明度 方板（当前色相）
                  Expanded(
                    child: AspectRatio(
                      aspectRatio: 1.25,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LayoutBuilder(builder: (lb, cons) {
                          _svSize = Size(cons.maxWidth, cons.maxHeight);
                          return GestureDetector(
                          onPanDown: (d) {
                            _pickSV(d.localPosition, _svSize);
                            setSheet(() {});
                          },
                          onPanUpdate: (d) {
                            _pickSV(d.localPosition, _svSize);
                            setSheet(() {});
                          },
                          child: CustomPaint(
                            painter: _SVFieldPainter(
                                HSVColor.fromAHSV(1, _hue, 1, 1).toColor()),
                          ),
                          );
                        }),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // 竖向色相条
                  SizedBox(
                    width: 26,
                    height: 128,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: GestureDetector(
                        onPanDown: (d) {
                          _pickHue(d.localPosition.dy, 128);
                          setSheet(() {});
                        },
                        onPanUpdate: (d) {
                          _pickHue(d.localPosition.dy, 128);
                          setSheet(() {});
                        },
                        child: CustomPaint(painter: _HueBarPainter()),
                      ),
                    ),
                  ),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  Text('#${_hex(_color)}',
                      style: const TextStyle(fontSize: 11.5,
                          fontFamily: 'monospace')),
                  const Spacer(),
                  Text('拖动能取任意颜色', style: AppText.meta),
                ]),
                const SizedBox(height: 16),
                _label('图层（上层盖下层）'),
                SizedBox(
                  height: 42,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: List.generate(_layerOn.length, (i) {
                  final on = _layerOn[i];
                  final active = _layer == i;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () {
                        setState(() => _layer = i);
                        setSheet(() {});
                      },
                      onLongPress: () {
                        setState(() => _layerOn[i] = !_layerOn[i]);
                        setSheet(() {});
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: active
                              ? const Color(0xFF3E6669)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: active
                              ? const Color(0xFF3E6669)
                              : Colors.black.withOpacity(.07)),
                        ),
                        child: Row(children: [
                          Icon(on ? Icons.layers : Icons.layers_clear,
                              size: 14,
                              color: active ? Colors.white
                                  : Colors.black.withOpacity(.45)),
                          const SizedBox(width: 5),
                          Text('${i + 1}层',
                              style: TextStyle(fontSize: 12,
                                  color: active ? Colors.white
                                      : AppColor.inkSoft)),
                        ]),
                      ),
                    ),
                  );
                }),
                  ),
                ),
                Text('点选切换层，长按隐藏',
                    style: TextStyle(fontSize: 10.5,
                        color: Colors.black.withOpacity(.35))),
                const SizedBox(height: 8),
                Row(children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      setState(() {
                        _layerOn.add(true);
                        _layer = _layerOn.length - 1;
                      });
                      setSheet(() {});
                    },
                    icon: const Icon(Icons.add, size: 15),
                    label: const Text('加一层',
                        style: TextStyle(fontSize: 12)),
                  ),
                  const SizedBox(width: 10),
                  Text('共 ${_layerOn.length} 层',
                      style: AppText.meta),
                ]),
                const SizedBox(height: 14),
                _label('纸纹'),
                Wrap(spacing: 8, runSpacing: 8, children:
                  List.generate(paperNames.length, (i) =>
                    _chip(paperNames[i], _paper == i, () {
                      setState(() => _paper = i);
                      setSheet(() {});
                    }))),
                const SizedBox(height: 6),
                SizedBox(
                  height: 44,
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(c).pop(),
                    child: const Text('收起'),
                  ),
                ),
                const SizedBox(height: 4),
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
  final List<bool> layerOn;
  _StrokePainter(this.strokes, this.paper, this.layerOn);

  @override
  void paint(Canvas canvas, Size size) {
    // 按图层从下到上绘制
    final ordered = List<Stroke>.from(strokes)
      ..sort((a, b) => a.layer.compareTo(b.layer));
    for (final s in ordered) {
      if (s.layer < layerOn.length && !layerOn[s.layer]) continue;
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
          case BrushKind.crayon:
            paint.color = s.color.withOpacity(.78);
            paint.strokeWidth = s.width * 1.15;
            paint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.6);
            break;
          case BrushKind.water:
            paint.color = s.color.withOpacity(.22);
            paint.strokeWidth = s.width * 2.6;
            paint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.2);
            break;
          case BrushKind.spray:
            // 喷枪：沿线撒点
            paint.color = s.color.withOpacity(.5);
            paint.strokeWidth = s.width;
            break;
          case BrushKind.neon:
            paint.color = s.color.withOpacity(.85);
            paint.strokeWidth = s.width * 1.3;
            paint.maskFilter = const MaskFilter.blur(BlurStyle.solid, 2.0);
            break;
          case BrushKind.chalk:
            paint.color = s.color.withOpacity(.62);
            paint.strokeWidth = s.width * 1.3;
            paint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.4);
            break;
          case BrushKind.ball:
            paint.color = s.color.withOpacity(.92);
            paint.strokeWidth = s.width * 0.75;
            break;
          case BrushKind.stamp:
            paint.color = s.color;
            paint.strokeWidth = s.width * 2.8;
            paint.maskFilter = const MaskFilter.blur(BlurStyle.solid, 1.0);
            break;
        }
      }

      // 用户设定的透明度与磨砂
      paint.color = paint.color.withOpacity(
          (paint.color.opacity * s.opacity).clamp(0.0, 1.0));
      if (s.grain > 0) {
        paint.maskFilter = MaskFilter.blur(
            BlurStyle.normal, s.grain * 2.6);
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

/// 全域取色板：横向连续色相 + 纵向明度，无分段色带
class _HueFieldPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // ① 横向连续彩虹（7 个色相锚点，平滑插值，没有 108 段切块）
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color(0xFFFF0000), Color(0xFFFFFF00), Color(0xFF00FF00),
            Color(0xFF00FFFF), Color(0xFF0000FF), Color(0xFFFF00FF),
            Color(0xFFFF0000),
          ],
          stops: [0.0, .167, .333, .5, .667, .833, 1.0],
        ).createShader(rect),
    );

    // ② 纵向：上白（低饱和高明度）→ 下黑（低明度）
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0x00FFFFFF),
            Color(0x66FFFFFF),
            Color(0xAA000000),
            Color(0xEE000000),
          ],
          stops: [0.0, 0.18, 0.62, 1.0],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_HueFieldPainter old) => false;
}

/// 饱和度-明度方板：横向 白→纯色，纵向 亮→暗
class _SVFieldPainter extends CustomPainter {
  final Color hueColor;
  _SVFieldPainter(this.hueColor);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // 底：纯色相，横向加白
    canvas.drawRect(rect, Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [Colors.white, hueColor],
      ).createShader(rect));
    // 上：加黑（明度）
    canvas.drawRect(rect, Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x00000000), Color(0xFF000000)],
      ).createShader(rect));
  }

  @override
  bool shouldRepaint(_SVFieldPainter old) => old.hueColor != hueColor;
}

/// 竖向色相条（连续）
class _HueBarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFFFF0000), Color(0xFFFFFF00), Color(0xFF00FF00),
          Color(0xFF00FFFF), Color(0xFF0000FF), Color(0xFFFF00FF),
          Color(0xFFFF0000),
        ],
      ).createShader(rect));
  }

  @override
  bool shouldRepaint(_HueBarPainter old) => false;
}
