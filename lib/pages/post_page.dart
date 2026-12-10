/// 帖子详情与评论
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/models.dart';
import '../core/theme.dart';
import 'user_page.dart';

class PostPage extends StatefulWidget {
  final Post post;
  const PostPage({super.key, required this.post});
  @override
  State<PostPage> createState() => _PostPageState();
}

class _PostPageState extends State<PostPage> {
  List<Reply> _replies = const [];
  bool _loading = true;
  bool _sending = false;
  final _input = TextEditingController();

  @override
  void initState() { super.initState(); _load(); }

  @override
  void dispose() { _input.dispose(); super.dispose(); }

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
                      CircleAvatar(radius: 12,
                        child: Text(p.author.characters.first,
                            style: const TextStyle(fontSize: 10))),
                      const SizedBox(width: 8),
                      Text('${p.author} · ${timeAgo(p.ts)}',
                          style: TextStyle(fontSize: 12,
                              color: Colors.black.withOpacity(0.45))),
                    ]),
                  ),
                  const SizedBox(height: 20),
                  _renderBody(p.body),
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
