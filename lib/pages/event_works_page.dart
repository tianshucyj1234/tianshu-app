/// 活动作品：看别人画了什么，也可以提交自己的
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';
import '../widgets/post_card.dart';
import 'draw_page.dart';
import 'media_viewer_page.dart';

class EventWorksPage extends StatefulWidget {
  final String eventId;
  final String title;
  const EventWorksPage({super.key, required this.eventId, required this.title});

  @override
  State<EventWorksPage> createState() => _EventWorksPageState();
}

class _EventWorksPageState extends State<EventWorksPage> {
  List _works = const [];
  int _reward = 0;
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final j = await ApiClient.get('/api/events/${widget.eventId}/works');
      if (j is Map) {
        setState(() {
          _works = (j['works'] is List) ? j['works'] : const [];
          _reward = (j['reward'] is num) ? (j['reward'] as num).toInt() : 0;
          _loading = false;
        });
      } else {
        setState(() => _loading = false);
      }
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _join() async {
    final ok = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => const DrawPage()));
    if (ok != true) return;
    final me = SessionScope.of(context).name ?? '';
    // 取最近一张存档作为提交
    try {
      final sp = await ApiClient.get('/api/media?author=${Uri.encodeComponent(me)}&status=all');
      String? url;
      if (sp is List && sp.isNotEmpty) {
        url = '${(sp.first as Map)['url'] ?? ''}';
      }
      if (url == null || url.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('没有找到作品，先在画板导出一次')));
        return;
      }
      await ApiClient.post('/api/events/${widget.eventId}/work',
          {'name': me, 'url': url});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('作品已提交')));
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('提交失败：$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(onPressed: _load,
              icon: const Icon(Icons.refresh, size: 20)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _join,
        icon: const Icon(Icons.brush, size: 18),
        label: const Text('画一张参选'),
      ),
      body: _loading
          ? const SkeletonList(count: 3)
          : _works.isEmpty
              ? EmptyState(
                  title: '还没有人交作品',
                  hint: _reward > 0 ? '获奖可得 $_reward 积分（第1名 3 倍）'
                      : '点右下角画一张参选',
                  icon: Icons.palette_outlined)
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: .82,
                  ),
                  itemCount: _works.length,
                  itemBuilder: (c, i) {
                    final m = _works[i] as Map;
                    final url = '${m['url'] ?? ''}';
                    return GestureDetector(
                      onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => MediaViewerPage(url: url))),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                color: const Color(0xFFDCE7E7),
                                width: double.infinity,
                                child: Image.network(
                                  ApiClient.mediaUrl(url),
                                  fit: BoxFit.cover,
                                  errorBuilder: (c, e, st) => const Icon(
                                      Icons.broken_image_outlined, size: 24),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(children: [
                            Text('${m['name'] ?? ''}', style: AppText.meta),
                            const Spacer(),
                            if (i == 0 && _reward > 0)
                              Text('推荐', style: TextStyle(
                                  fontSize: 10,
                                  color: const Color(0xFFB08D3E))),
                          ]),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}
