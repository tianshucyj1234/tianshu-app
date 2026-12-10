/// 板块列表与板块内帖子
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/models.dart';
import '../widgets/compose_sheet.dart';
import '../widgets/post_card.dart';
import 'post_page.dart';

class BoardsTab extends StatelessWidget {
  const BoardsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('板块')),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        ...Board.all.map((b) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 18, vertical: 10),
              title: Text(b.name, style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w600)),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(b.desc, style: TextStyle(fontSize: 12.5,
                    color: Colors.black.withOpacity(0.45))),
              ),
              trailing: const Icon(Icons.chevron_right, size: 20),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => BoardPage(board: b))),
            ),
          ),
        )),
      ]),
    );
  }
}

class BoardPage extends StatefulWidget {
  final Board board;
  const BoardPage({super.key, required this.board});
  @override
  State<BoardPage> createState() => _BoardPageState();
}

class _BoardPageState extends State<BoardPage> {
  List<Post> _posts = const [];
  bool _loading = true;
  String? _err;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _err = null; });
    try {
      final raw = await ApiClient.get('/api/posts?board=${widget.board.id}');
      final all = Post.listFrom(raw);
      setState(() {
        _posts = all.where((p) => p.board == widget.board.id).toList();
        _loading = false;
      });
    } on ApiException catch (e) {
      setState(() { _err = e.message; _loading = false; });
    } catch (_) {
      setState(() { _err = '加载失败'; _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(widget.board.name)),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final ok = await showModalBottomSheet<bool>(
            context: context, isScrollControlled: true,
            builder: (_) => ComposeSheet(defaultBoard: widget.board.id),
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
                  ? const EmptyState(title: '这个板块还没有帖子',
                      hint: '点右下角 + 发第一帖')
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
                                builder: (_) => PostPage(post: _posts[i]))),
                        ),
                      ),
                    ),
    );
  }
}
