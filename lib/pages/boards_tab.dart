/// 板块列表与板块内帖子
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';
import '../widgets/post_card.dart';
import 'board_page.dart';
import 'notices_page.dart';
import 'post_page.dart';
import 'search_page.dart';

class BoardsTab extends StatefulWidget {
  const BoardsTab({super.key});
  @override
  State<BoardsTab> createState() => _BoardsTabState();
}

class _BoardsTabState extends State<BoardsTab> {
  Map<String, int> _counts = {};
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final j = await ApiClient.get('/api/posts?limit=200');
      final posts = Post.listFrom(j);
      final m = <String, int>{};
      for (final p in posts) {
        m[p.board] = (m[p.board] ?? 0) + 1;
      }
      setState(() { _counts = m; _loading = false; });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  static const _groups = <String, List<String>>{
    '讨论': ['general', 'tech', 'ai', 'qa'],
    '创作': ['share', 'game', 'art'],
    '生活与学习': ['life', 'study'],
    '站务': ['feedback', 'meta'],
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('板块'), actions: [
        IconButton(onPressed: _load,
            icon: const Icon(Icons.refresh, size: 20)),
      ]),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
          children: [
            // 快捷入口
            Row(children: [
              Expanded(child: _quick(Icons.campaign_outlined, '公告',
                  const NoticesPage())),
              const SizedBox(width: 10),
              Expanded(child: _quick(Icons.search, '搜索',
                  const SearchPage())),
              const SizedBox(width: 10),
              Expanded(child: _quick(Icons.local_fire_department_outlined,
                  '精华', null)),
            ]),
            const SizedBox(height: 18),
            ..._groups.entries.map((g) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 6, 4, 10),
                    child: Text(g.key, style: TextStyle(fontSize: 11.5,
                        letterSpacing: 1.2, fontWeight: FontWeight.w600,
                        color: Colors.black.withOpacity(0.38))),
                  ),
                  ...g.value.map((id) {
                    final b = Board.all.firstWhere((x) => x.id == id,
                        orElse: () => Board.all.first);
                    final n = _counts[id] ?? 0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GlassCard(
                        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                        onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => BoardPage(board: b))),
                        child: Row(children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(b.name, style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w600)),
                                const SizedBox(height: 5),
                                Text(b.desc, style: TextStyle(fontSize: 12,
                                    height: 1.5,
                                    color: Colors.black.withOpacity(0.42))),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('$n', style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w600,
                                  color: AppColor.ink)),
                              Text('帖', style: AppText.meta),
                            ],
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.chevron_right, size: 18),
                        ]),
                      ),
                    );
                  }),
                  const SizedBox(height: 6),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _quick(IconData icon, String label, Widget? page) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: 14),
      onTap: page == null
          ? null
          : () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => page)),
      child: Column(children: [
        Icon(icon, size: 19, color: AppColor.inkSoft),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(fontSize: 11.5)),
      ]),
    );
  }
}
