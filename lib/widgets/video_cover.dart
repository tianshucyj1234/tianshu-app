/// 视频封面：用 video_player 初始化后暂停，显示第一帧
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../core/api.dart';

class VideoCover extends StatefulWidget {
  final String url;
  const VideoCover({super.key, required this.url});

  @override
  State<VideoCover> createState() => _VideoCoverState();
}

class _VideoCoverState extends State<VideoCover> {
  VideoPlayerController? _c;
  bool _ok = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final c = VideoPlayerController.networkUrl(
          Uri.parse(ApiClient.mediaUrl(widget.url)));
      await c.initialize();
      await c.seekTo(const Duration(milliseconds: 100));
      await c.pause();
      if (!mounted) {
        c.dispose();
        return;
      }
      setState(() { _c = c; _ok = true; });
    } catch (_) {}
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ok || _c == null) {
      return Container(
        color: const Color(0xFFDCE7E7),
        alignment: Alignment.center,
        child: const Icon(Icons.play_circle_outline, size: 30,
            color: Color(0x66000000)),
      );
    }
    return Stack(fit: StackFit.expand, children: [
      FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: _c!.value.size.width == 0 ? 16 : _c!.value.size.width,
          height: _c!.value.size.height == 0 ? 9 : _c!.value.size.height,
          child: VideoPlayer(_c!),
        ),
      ),
      const Center(
        child: Icon(Icons.play_circle_fill, size: 32,
            color: Colors.white70),
      ),
    ]);
  }
}
