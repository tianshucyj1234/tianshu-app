/// 我的帖子 / 我的收藏
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/models.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/post_card.dart';
import 'post_page.dart';

/// 我的帖子 / 我的收藏（共用一个页面，mode 区分）
class MyListPage extends StatefulWidget {
  final bool favorites;
  const MyListPage({super.key, this.favorites = false});

  @override
  State<MyListPage> createState() => _MyListPageState();
}

class _MyListPageState extends State<MyListPage> {
  List<Post> _posts = const [];
  List _favs = const [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final me = SessionScope.of(context).name ?? '';
    try {
      if (widget.favorites) {
        final j = await ApiClient.get(
            '/api/favorites?user=${Uri.encodeComponent(me)}');
        setState(() { _favs = (j is List) ? j : []; _loading = false; });
      } else {
        final j = await ApiClient.get('/api/posts');
        final all = Post.listFrom(j);
        setState(() {
          _posts = all.where((p) => p.author == me).toList();
          _loading = false;
        });
      }
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(widget.favorites ? '我的收藏' : '我的帖子'),
        actions: [IconButton(onPressed: _load,
            icon: const Icon(Icons.refresh, size: 20))],
      ),
      body: _loading
          ? const SkeletonList(count: 3)
          : widget.favorites
              ? (_favs.isEmpty
                  ? const EmptyState(title: '还没有收藏', icon: Icons.star_outline)
                  : ListView.separated(
                      padding: const EdgeInsets.all(14),
                      itemCount: _favs.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (c, i) {
                        final f = _favs[i] as Map;
                        return Card(
                          child: ListTile(
                            title: Text('${f['title'] ?? '（帖子已删除）'}',
                                maxLines: 2, overflow: TextOverflow.ellipsis),
                            subtitle: Text('${f['author'] ?? ''}',
                                style: AppText.meta),
                          ),
                        );
                      },
                    ))
              : (_posts.isEmpty
                  ? const EmptyState(title: '还没发过帖子',
                      icon: Icons.article_outlined)
                  : ListView.separated(
                      padding: const EdgeInsets.all(14),
                      itemCount: _posts.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (c, i) => PostCard(
                        post: _posts[i],
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => PostPage(post: _posts[i]))),
                      ),
                    )),
    );
  }
}
