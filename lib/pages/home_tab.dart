import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/models.dart';
import '../widgets/compose_sheet.dart';
import '../widgets/post_card.dart';
import 'post_page.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});
  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> with AutomaticKeepAliveClientMixin {
  List<Post> _posts = const [];
  bool _loading = true;
  String? _err;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _err = null; });
    try {
      final raw = await ApiClient.get('/api/posts');
      setState(() { _posts = Post.listFrom(raw); _loading = false; });
    } on ApiException catch (e) {
      setState(() { _err = e.message; _loading = false; });
    } catch (_) {
      setState(() { _err = '加载失败'; _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('天枢论坛', style: TextStyle(letterSpacing: 4)),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh, size: 20)),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final ok = await showModalBottomSheet<bool>(
            context: context, isScrollControlled: true,
            builder: (_) => const ComposeSheet(),
          );
          if (ok == true) _load();
        },
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _err != null
              ? ErrorState(message: _err!, onRetry: _load)
              : _posts.isEmpty
                  ? const EmptyState(title: '还没有帖子', hint: '点右下角 + 发第一帖')
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(14, 6, 14, 96),
                        itemCount: _posts.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (c, i) => PostCard(
                          post: _posts[i],
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => PostPage(post: _posts[i])),
                          ),
                        ),
                      ),
                    ),
    );
  }
}
