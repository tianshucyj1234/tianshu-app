/// 媒体查看器：图片放大 / 视频播放（带控制条）
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../core/api.dart';

class MediaViewerPage extends StatefulWidget {
  final String url;
  final bool isVideo;
  const MediaViewerPage({super.key, required this.url, this.isVideo = false});

  @override
  State<MediaViewerPage> createState() => _MediaViewerPageState();
}

class _MediaViewerPageState extends State<MediaViewerPage> {
  VideoPlayerController? _c;
  bool _ready = false;
  String? _err;

  @override
  void initState() {
    super.initState();
    if (widget.isVideo) _initVideo();
  }

  Future<void> _initVideo() async {
    try {
      final c = VideoPlayerController.networkUrl(
          Uri.parse(ApiClient.mediaUrl(widget.url)));
      await c.initialize();
      await c.setLooping(true);
      await c.play();
      if (!mounted) return;
      setState(() { _c = c; _ready = true; });
    } catch (e) {
      if (!mounted) return;
      setState(() => _err = '视频加载失败：$e');
    }
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(widget.isVideo ? '视频' : '图片',
            style: const TextStyle(fontSize: 15)),
      ),
      body: Center(child: _body()),
    );
  }

  Widget _body() {
    if (!widget.isVideo) {
      return InteractiveViewer(
        minScale: 1,
        maxScale: 4,
        child: Image.network(
          ApiClient.mediaUrl(widget.url),
          fit: BoxFit.contain,
          loadingBuilder: (c, child, p) => p == null
              ? child
              : const Center(child: CircularProgressIndicator(strokeWidth: 2)),
          errorBuilder: (c, e, st) => const Text('图片加载失败',
              style: TextStyle(color: Colors.white70, fontSize: 13)),
        ),
      );
    }
    if (_err != null) {
      return Text(_err!, style: const TextStyle(color: Colors.white70,
          fontSize: 13));
    }
    if (!_ready || _c == null) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }
    return AspectRatio(
      aspectRatio: _c!.value.aspectRatio == 0 ? 16 / 9 : _c!.value.aspectRatio,
      child: Stack(alignment: Alignment.bottomCenter, children: [
        VideoPlayer(_c!),
        _controls(),
      ]),
    );
  }

  Widget _controls() {
    final c = _c!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      color: Colors.black45,
      child: Row(children: [
        IconButton(
          icon: Icon(c.value.isPlaying ? Icons.pause : Icons.play_arrow,
              color: Colors.white),
          onPressed: () {
            setState(() {
              c.value.isPlaying ? c.pause() : c.play();
            });
          },
        ),
        Expanded(
          child: VideoProgressIndicator(c, allowScrubbing: true,
              colors: const VideoProgressColors(
                  playedColor: Colors.white70,
                  bufferedColor: Colors.white24,
                  backgroundColor: Colors.white12)),
        ),
      ]),
    );
  }
}
