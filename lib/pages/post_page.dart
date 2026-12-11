/// 帖子详情与评论
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/models.dart';
import '../core/session.dart';
import '../core/theme.dart';
import 'search_page.dart';
import 'user_page.dart';

class PostPage extends StatefulWidget {
  final Post post;
  const PostPage({super.key, required this.post});
  @override
  State<PostPage> createState() => _PostPageState();
}

class _PostPageState extends State<PostPage> {
  List<Reply> _replies = const [];
  int _views = 0;
  String _avatar = '';

  Future<void> _loadAvatar() async {
    try {
      final j = await ApiClient.get(
          '/api/profile/${Uri.encodeComponent(widget.post.author)}');
      if (j is Map && j['avatar'] is String) {
        setState(() => _avatar = j['avatar'] as String);
      }
    } catch (_) {}
  }
  int _likes = 0;
  bool _liked = false;
  bool _fav = false;
  bool _loading = true;
  bool _sending = false;
  final _input = TextEditingController();

  @override
  void initState() { super.initState(); _load(); _loadViews(); _loadAvatar(); _loadMeta(); }

  @override
  void dispose() { _input.dispose(); super.dispose(); }

  Future<void> _loadMeta() async {
    try {
      final j = await ApiClient.get('/api/posts/${widget.post.id}');
      if (j is Map && j['likes'] is num) {
        setState(() => _likes = (j['likes'] as num).toInt());
      }
    } catch (_) {}
  }

  Future<void> _toggleLike() async {
    try {
      final me = SessionScope.of(context).name ?? '';
      final r = await ApiClient.post(
          '/api/posts/${widget.post.id}/like', {'name': me});
      if (!mounted) return;
      if (r is Map) {
        setState(() {
          if (r['likes'] is num) _likes = (r['likes'] as num).toInt();
          if (r['liked'] is bool) _liked = r['liked'] as bool;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('点赞失败：$e')));
    }
  }

  Future<void> _toggleFav() async {
    try {
      final me = SessionScope.of(context).name ?? '';
      if (_fav) {
        await ApiClient.delete(
            '/api/posts/${widget.post.id}/fav?user=${Uri.encodeComponent(me)}');
      } else {
        await ApiClient.post(
            '/api/posts/${widget.post.id}/fav?user=${Uri.encodeComponent(me)}',
            {});
      }
      if (!mounted) return;
      setState(() => _fav = !_fav);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_fav ? '已收藏' : '已取消收藏')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('操作失败：$e')));
    }
  }

  Future<void> _loadViews() async {
    final me = SessionScope.of(context).name ?? '';
    try {
      final j = await ApiClient.post(
          '/api/posts/${widget.post.id}/view', {'name': me});
      if (j is Map && j['views'] is num) {
        setState(() => _views = (j['views'] as num).toInt());
      }
    } catch (_) {}
  }

  Future<void> _load() async {
    try {
      final raw = await ApiClient.get('/api/posts/${widget.post.id}/replies');
      setState(() { _replies = Reply.listFrom(raw); _loading = false; });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _send() async {
    final txt = _input.text.trim();
    if (txt.isEmpty) return;
    setState(() => _sending = true);
    try {
      await ApiClient.post('/api/posts/${widget.post.id}/replies', {'body': txt});
      _input.clear();
      FocusScope.of(context).unfocus();
      await _load();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  List<String> _tagsOf(String body) {
    final out = <String>[];
    final re = RegExp(r'#([\u4e00-\u9fa5A-Za-z0-9_]{1,20})');
    for (final m in re.allMatches(body)) {
      final t = m.group(1)!;
      if (!out.contains(t)) out.add(t);
    }
    return out;
  }

  Widget _actBtn(IconData icon, String label, Color? active,
      VoidCallback onTap) {
    final col = active ?? Colors.black.withOpacity(.45);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(children: [
          Icon(icon, size: 17, color: col),
          const SizedBox(width: 5),
          Text(label, style: TextStyle(fontSize: 12, color: col)),
        ]),
      ),
    );
  }

  bool _isImg(String line) {
    final t = line.trim().toLowerCase();
    if (!t.startsWith('http')) return false;
    return t.endsWith('.png') || t.endsWith('.jpg') || t.endsWith('.jpeg') ||
        t.endsWith('.gif') || t.endsWith('.webp');
  }

  Widget _renderBody(String body) {
    final lines = body.split('\n');
    final widgets = <Widget>[];
    for (final line in lines) {
      if (_isImg(line)) {
        widgets.add(Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(line.trim(),
                fit: BoxFit.cover,
                loadingBuilder: (c, child, prog) => prog == null
                    ? child
                    : const SizedBox(height: 120,
                        child: Center(child: CircularProgressIndicator(
                            strokeWidth: 2))),
                errorBuilder: (c, e, st) => Container(
                  height: 90,
                  alignment: Alignment.center,
                  color: const Color(0x11000000),
                  child: const Text('图片加载失败',
                      style: TextStyle(fontSize: 12)))),
          ),
        ));
      } else if (line.trim().isNotEmpty) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: SelectableText(line,
              style: const TextStyle(fontSize: 14.5, height: 1.85)),
        ));
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widgets,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.post;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('帖子')),
      body: Column(children: [
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : ListView(padding: const EdgeInsets.all(18), children: [
                  Text(p.title,
                      style: const TextStyle(fontSize: 22,
                          fontWeight: FontWeight.w600, height: 1.4)),
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => UserPage(name: p.author))),
                    child: Row(children: [
                      ClipOval(
                        child: SizedBox(
                          width: 24, height: 24,
                          child: _avatar.isEmpty
                              ? Container(
                                  color: const Color(0xFFDCEBEC),
                                  alignment: Alignment.center,
                                  child: Text(p.author.characters.first,
                                      style: const TextStyle(fontSize: 10,
                                          color: Color(0xFF2E4E50))),
                                )
                              : Image.network(
                                  ApiClient.mediaUrl(_avatar),
                                  fit: BoxFit.cover,
                                  errorBuilder: (c, e, st) => Container(
                                    color: const Color(0xFFDCEBEC),
                                    alignment: Alignment.center,
                                    child: Text(p.author.characters.first,
                                        style: const TextStyle(fontSize: 10,
                                            color: Color(0xFF2E4E50))),
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text('${p.author} · ${timeAgo(p.ts)}'
                      '${_views > 0 ? ' · $_views 次浏览' : ''}',
                          style: TextStyle(fontSize: 12,
                              color: Colors.black.withOpacity(0.45))),
                    ]),
                  ),
                  const SizedBox(height: 14),
                  Row(children: [
                    _actBtn(
                      _liked ? Icons.favorite : Icons.favorite_border,
                      _likes > 0 ? '$_likes' : '点赞',
                      _liked ? const Color(0xFFC0455E) : null,
                      _toggleLike,
                    ),
                    const SizedBox(width: 18),
                    _actBtn(
                      _fav ? Icons.bookmark : Icons.bookmark_border,
                      _fav ? '已收藏' : '收藏',
                      _fav ? const Color(0xFF3E6669) : null,
                      _toggleFav,
                    ),
                    const SizedBox(width: 18),
                    _actBtn(Icons.chat_bubble_outline, '${_replies.length}', null,
                        () {}),
                  ]),
                  const SizedBox(height: 18),
                  _renderBody(p.body),
                  if (_tagsOf(p.body).isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Wrap(
                        spacing: 8, runSpacing: 8,
                        children: _tagsOf(p.body).map((t) => GestureDetector(
                          onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) =>
                                  SearchPage(initialQuery: t))),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDCEBEC),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text('#$t', style: const TextStyle(
                                fontSize: 11.5, color: Color(0xFF2E4E50))),
                          ),
                        )).toList(),
                      ),
                    ),
                  const Divider(height: 46),
                  Text('${_replies.length} 条评论',
                      style: TextStyle(fontSize: 13,
                          color: Colors.black.withOpacity(0.4))),
                  const SizedBox(height: 14),
                  if (_replies.isEmpty)
                    Text('还没有人评论',
                        style: TextStyle(fontSize: 13,
                            color: Colors.black.withOpacity(0.3)))
                  else
                    ..._replies.map((r) => Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(radius: 14,
                            child: Text(
                                r.author.isEmpty ? '?' : r.author.characters.first,
                                style: const TextStyle(fontSize: 11))),
                          const SizedBox(width: 10),
                          Expanded(child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(r.author, style: TextStyle(fontSize: 11.5,
                                  color: Colors.black.withOpacity(0.45))),
                              const SizedBox(height: 3),
                              Text(r.body, style: const TextStyle(
                                  height: 1.7, fontSize: 14.5)),
                            ],
                          )),
                        ]),
                    )),
                ]),
        ),
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: AppColor.line)),
            ),
            child: Row(children: [
              Expanded(child: TextField(
                controller: _input,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                decoration: InputDecoration(
                  hintText: '写评论…',
                  isDense: true,
                  fillColor: AppColor.paper,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: BorderSide.none,
                  ),
                ),
              )),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _sending ? null : _send,
                icon: const Icon(Icons.send_rounded, size: 18),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}
