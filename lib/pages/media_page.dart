/// 媒体墙：图片 / 视频流
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/post_card.dart';
import 'upload_page.dart';
import 'media_viewer_page.dart';
import '../widgets/video_cover.dart';

class MediaPage extends StatefulWidget {
  const MediaPage({super.key});
  @override
  State<MediaPage> createState() => _MediaPageState();
}

class _MediaPageState extends State<MediaPage> {
  List _items = [];
  bool _loading = true;
  String? _err;
  String _filter = 'all';

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _err = null; });
    try {
      final j = await ApiClient.get('/api/media');
      final list = (j is List) ? j : [];
      setState(() {
        _items = list.where((m) => m is Map && m['status'] != 'pending').toList();
        _loading = false;
      });
    } on ApiException catch (e) {
      setState(() { _err = e.message; _loading = false; });
    } catch (_) {
      setState(() { _err = '加载失败'; _loading = false; });
    }
  }

  String _kindOf(Map m) {
    final k = '${m['kind'] ?? ''}';
    if (k == 'image' || k == 'video') return k;
    final t = '${m['type'] ?? ''}'.toLowerCase();
    if (t.startsWith('image')) return 'image';
    if (t.startsWith('video')) return 'video';
    final n = '${m['name'] ?? m['url'] ?? m['path'] ?? ''}'.toLowerCase();
    for (final e in ['.mp4', '.mov', '.webm', '.mkv', '.avi']) {
      if (n.endsWith(e)) return 'video';
    }
    for (final e in ['.png', '.jpg', '.jpeg', '.gif', '.webp', '.bmp']) {
      if (n.endsWith(e)) return 'image';
    }
    return 'other';
  }

  List get _shown {
    if (_filter == 'all') return _items;
    return _items
        .where((m) => _kindOf(m as Map) == _filter).toList();
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown;
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const UploadPage()));
          _load();
        },
        icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
        label: const Text('上传'),
      ),
      appBar: AppBar(
        title: const Text('媒体'),
        actions: [IconButton(onPressed: _load,
            icon: const Icon(Icons.refresh, size: 20))],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(46),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
            child: Row(children: [
              _chip('all', '全部'),
              const SizedBox(width: 8),
              _chip('image', '图片'),
              const SizedBox(width: 8),
              _chip('video', '视频'),
            ]),
          ),
        ),
      ),
      body: _loading
          ? const SkeletonList(count: 4)
          : _err != null
              ? ErrorState(message: _err!, onRetry: _load)
              : shown.isEmpty
                  ? const EmptyState(title: '还没有内容',
                      hint: '点右下角「上传」发图片或视频',
                      icon: Icons.perm_media_outlined)
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: GridView.builder(
                        padding: const EdgeInsets.all(14),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: .82,
                        ),
                        itemCount: shown.length,
                        itemBuilder: (c, i) {
                          final m = shown[i] as Map;
                          final isVideo = _kindOf(m) == 'video';
                          final url = '${m['url'] ?? m['path'] ?? ''}';
                          return GestureDetector(
                            onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                    builder: (_) => MediaViewerPage(
                                        url: url, isVideo: isVideo))),
                            child: Card(
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AspectRatio(
                                  aspectRatio: 1.35,
                                  child: Container(
                                    color: const Color(0xFFDCE7E7),
                                    alignment: Alignment.center,
                                    child: isVideo
                                        ? VideoCover(url: url)
                                        : Image.network(
                                            ApiClient.mediaUrl(
                                                '${m['url'] ?? m['path'] ?? ''}'),
                                            fit: BoxFit.cover,
                                            errorBuilder: (c, e, st) =>
                                                const Icon(Icons.image_outlined,
                                                    size: 28,
                                                    color: Color(0x44000000)),
                                          ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Text('${m['author'] ?? ''} · ${timeAgo(
                                      (m['ts'] is num) ? (m['ts'] as num).toInt() : null)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppText.meta),
                                ),
                              ],
                            ),
                          ),
                          );
                        },
                      ),
                    ),
    );
  }

  Widget _chip(String key, String label) {
    final on = _filter == key;
    return GestureDetector(
      onTap: () => setState(() => _filter = key),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: on ? AppColor.ink : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColor.line),
        ),
        child: Text(label, style: TextStyle(fontSize: 12.5,
            color: on ? Colors.white : AppColor.inkSoft)),
      ),
    );
  }
}
