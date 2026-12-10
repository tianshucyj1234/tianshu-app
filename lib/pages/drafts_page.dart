/// 草稿箱：多份草稿的列表
import 'package:flutter/material.dart';
import '../core/drafts.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';
import '../widgets/post_card.dart';

class DraftsPage extends StatefulWidget {
  const DraftsPage({super.key});
  @override
  State<DraftsPage> createState() => _DraftsPageState();
}

class _DraftsPageState extends State<DraftsPage> {
  List<Draft> _items = const [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final all = await Drafts.list();
    if (!mounted) return;
    setState(() { _items = all; _loading = false; });
  }

  String _ago(int ts) {
    if (ts == 0) return '';
    final d = DateTime.now().millisecondsSinceEpoch - ts;
    if (d < 3600000) return '${d ~/ 60000} 分钟前';
    if (d < 86400000) return '${d ~/ 3600000} 小时前';
    return '${d ~/ 86400000} 天前';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('草稿箱'),
        actions: [
          if (_items.isNotEmpty)
            TextButton(
              onPressed: () async {
                await Drafts.clear();
                _load();
              },
              child: const Text('清空', style: TextStyle(fontSize: 13)),
            ),
        ],
      ),
      body: _loading
          ? const SkeletonList(count: 3)
          : _items.isEmpty
              ? const EmptyState(
                  title: '草稿箱是空的',
                  hint: '写帖时点「存草稿」就会出现在这里',
                  icon: Icons.drafts_outlined)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
                    itemCount: _items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (c, i) {
                      final d = _items[i];
                      return GlassCard(
                        padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
                        child: Row(children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                    d.title.isEmpty
                                        ? '（无标题）'
                                        : d.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 14.5,
                                        fontWeight: FontWeight.w600)),
                                const SizedBox(height: 6),
                                Text(d.body,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 12,
                                        height: 1.55,
                                        color: Colors.black
                                            .withOpacity(.45))),
                                const SizedBox(height: 6),
                                Text('${d.board} · ${_ago(d.ts)}',
                                    style: AppText.meta),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 18,
                                color: Color(0xFFC0392B)),
                            onPressed: () async {
                              await Drafts.remove(d.id);
                              _load();
                            },
                          ),
                        ]),
                      );
                    },
                  ),
                ),
    );
  }
}
