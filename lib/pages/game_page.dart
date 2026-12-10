/// 作品运行器（WebView）
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../core/api.dart';
import '../core/theme.dart';

/// 作品运行器：WebView 加载 /workshop/<id>/<entry>
/// 支持 ZIP 包（HTML + JS + CSS + 图片 + 音频）
class GamePage extends StatefulWidget {
  final String id;
  final String title;
  const GamePage({super.key, required this.id, required this.title});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  late final WebViewController _c;
  bool _loading = true;
  String? _err;

  @override
  void initState() {
    super.initState();
    _c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF1B1815))
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) { if (mounted) setState(() => _loading = false); },
        onWebResourceError: (e) {
          if (mounted) setState(() { _err = '加载失败：${e.description}'; _loading = false; });
        },
      ))
      ..loadRequest(Uri.parse(
          '${ApiClient.base}/workshop/${widget.id}/index.html'));
    // 计一次游玩
    ApiClient.post('/api/workshop/${widget.id}/play', {}).catchError((_) => {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: const Color(0xFF121212),
        foregroundColor: Colors.white,
        title: Text(widget.title,
            style: const TextStyle(fontSize: 15, color: Colors.white)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, size: 20),
            onPressed: () { setState(() => _loading = true); _c.reload(); },
          ),
        ],
      ),
      body: Stack(children: [
        WebViewWidget(controller: _c),
        if (_loading)
          const ColoredBox(
            color: Color(0xFF121212),
            child: Center(child: CircularProgressIndicator(
                color: Colors.white70, strokeWidth: 2)),
          ),
        if (_err != null)
          ColoredBox(
            color: const Color(0xFF121212),
            child: Center(child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.broken_image_outlined,
                    color: Colors.white38, size: 32),
                const SizedBox(height: 14),
                Text(_err!, style: const TextStyle(
                    color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 18),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white70,
                      side: const BorderSide(color: Colors.white24)),
                  onPressed: () { setState(() { _err = null; _loading = true; }); _c.reload(); },
                  child: const Text('重试'),
                ),
              ],
            )),
          ),
      ]),
    );
  }
}
