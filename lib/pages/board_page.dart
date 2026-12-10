/// 单个板块：帖子列表 + 板块内分类
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/compose_sheet.dart';
import '../widgets/glass.dart';
import '../widgets/post_card.dart';
import 'post_page.dart';

class BoardPage extends StatefulWidget {
  final Board board;
  const BoardPage({super.key, required this.board});
  @override
  State<BoardPage> createState() => _BoardPageState();
}

class _BoardPageState extends State<BoardPage> {
  List<Post> _all = const [];
  bool _loading = true;
  String? _err;
  String _sort = 'new';   // new / hot / mine

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _err = null; });
    try {
      final j = await ApiClient.get(
          '/api/posts?board=${Uri.encodeComponent(widget.board.id)}');
      setState(() { _all = Post.listFrom(j); _loading = false; });
    } on ApiException catch (e) {
      setState(() { _err = e.message; _loading = false; });
    } catch (_) {
      setState(() { _err = '加载失败'; _loading = false; });
    }
  }

  List<Post> get _shown {
    final list = List<Post>.from(_all);
    if (_sort == 'hot') {
      list.sort((a, b) => b.replies.compareTo(a.replies));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(widget.board.name),
        actions: [
          IconButton(onPressed: _load,
              icon: const Icon(Icons.refresh, size: 20)),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final ok = await showModalBottomSheet<bool>(
            context: context,
            isScrollControlled: true,
            builder: (_) => ComposeSheet(defaultBoard: widget.board.id),
          );
          if (ok == true) _load();
        },
        child: const Icon(Icons.add),
      ),
      body: Column(children: [
        // 板块头
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: GlassCard(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Row(children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.board.desc, style: TextStyle(fontSize: 12,
                        height: 1.6, color: Colors.black.withOpacity(0.45))),
                    const SizedBox(height: 8),
                    Text('${_all.length} 篇帖子',
                        style: AppText.meta),
                  ],
                ),
              ),
              Container(
                width: 42, height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFDCEBEC),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(widget.board.name.characters.first,
                    style: const TextStyle(fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2E4E50))),
              ),
            ]),
          ),
        ),
        // 板块内分类
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            children: [
              _chip('new', '最新'),
              _chip('hot', '最热'),
              _chip('mine', '我的'),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const SkeletonList(count: 3)
              : _err != null
                  ? ErrorState(message: _err!, onRetry: _load)
                  : _shown.isEmpty
                      ? const EmptyState(title: '这个板块还没有帖子',
                          hint: '点右下角 + 发第一帖',
                          icon: Icons.article_outlined)
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 100),
                            itemCount: _shown.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (c, i) => PostCard(
                              post: _shown[i],
                              onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(builder: (_) =>
                                      PostPage(post: _shown[i]))),
                            ),
                          ),
                        ),
        ),
      ]),
    );
  }

  Widget _chip(String key, String label) {
    final on = _sort == key;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => setState(() => _sort = key),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: on ? const Color(0xFF3E6669) : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: on
                ? const Color(0xFF3E6669)
                : Colors.black.withOpacity(.08)),
          ),
          child: Text(label, style: TextStyle(fontSize: 12.5,
              fontWeight: on ? FontWeight.w600 : FontWeight.w400,
              color: on ? Colors.white : const Color(0xFF466063))),
        ),
      ),
    );
  }
}
