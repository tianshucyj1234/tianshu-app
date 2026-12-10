/// 藏书阁：长文区（投稿需审核）
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';
import '../widgets/post_card.dart';

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});
  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  List _items = const [];
  bool _loading = true;
  bool _mine = false;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final me = SessionScope.of(context).name ?? '';
    setState(() => _loading = true);
    try {
      final j = await ApiClient.get(_mine
          ? '/api/library?mine=${Uri.encodeComponent(me)}'
          : '/api/library');
      setState(() {
        _items = (j is List) ? j : const [];
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _submit() async {
    final t = TextEditingController();
    final sm = TextEditingController();
    final b = TextEditingController();
    final tg = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('投稿到藏书阁'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: t,
                decoration: const InputDecoration(hintText: '标题（必填）')),
            const SizedBox(height: 10),
            TextField(controller: sm,
                decoration: const InputDecoration(hintText: '一句话摘要')),
            const SizedBox(height: 10),
            TextField(controller: tg,
                decoration: const InputDecoration(hintText: '标签，用逗号分隔')),
            const SizedBox(height: 10),
            TextField(controller: b, maxLines: 8,
                decoration: const InputDecoration(
                    hintText: '正文（至少 200 字）')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false),
              child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(d, true),
              child: const Text('提交审核')),
        ],
      ),
    );
    if (ok != true) return;
    if (t.text.trim().isEmpty) return;
    try {
      final r = await ApiClient.post('/api/library/submit', {
        'title': t.text.trim(),
        'summary': sm.text.trim(),
        'body': b.text.trim(),
        'tags': tg.text.trim(),
        'series': '',
      });
      if (!mounted) return;
      final st = (r is Map) ? '${r['status']}' : '';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(st == 'pending' ? '已提交，等待管理员审核' : '已提交')));
      setState(() => _mine = true);
      _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('提交失败：${e.message}')));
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
        title: const Text('藏书阁'),
        actions: [
          TextButton(
            onPressed: () { setState(() => _mine = !_mine); _load(); },
            child: Text(_mine ? '看全部' : '我的投稿',
                style: const TextStyle(fontSize: 13)),
          ),
          IconButton(onPressed: _load,
              icon: const Icon(Icons.refresh, size: 20)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _submit,
        icon: const Icon(Icons.edit_note, size: 18),
        label: const Text('投稿'),
      ),
      body: _loading
          ? const SkeletonList(count: 3)
          : _items.isEmpty
              ? EmptyState(
                  title: _mine ? '你还没有投稿' : '藏书阁还空着',
                  hint: '点右下角「投稿」，写点能留很久的东西',
                  icon: Icons.menu_book_outlined)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
                    itemCount: _items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (c, i) {
                      final m = _items[i] as Map;
                      final pending = '${m['status']}' == 'pending';
                      final rejected = '${m['status']}' == 'rejected';
                      return GlassCard(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                        onTap: pending || rejected ? null : () {
                          Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => LibraryReadPage(
                                  id: '${m['id']}',
                                  title: '${m['title']}')));
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${m['title']}',
                                maxLines: 2, overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 16,
                                    height: 1.4,
                                    fontWeight: FontWeight.w600)),
                            if ('${m['summary']}'.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text('${m['summary']}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 12.5,
                                      height: 1.6,
                                      color: Colors.black.withOpacity(.5))),
                            ],
                            const SizedBox(height: 12),
                            Row(children: [
                              Text('${m['author']}', style: AppText.meta),
                              const SizedBox(width: 10),
                              Text('${m['reads'] ?? 0} 人读过',
                                  style: AppText.meta),
                              const Spacer(),
                              if (pending)
                                _tag('审核中', const Color(0xFFB08D3E))
                              else if (rejected)
                                _tag('未通过', const Color(0xFFC0392B))
                              else
                                _tag('已发布', const Color(0xFF2E7D4F)),
                            ]),
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }

  Widget _tag(String t, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: c.withOpacity(.10),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(t, style: TextStyle(fontSize: 10, color: c)),
      );
}

/// 阅读页
class LibraryReadPage extends StatefulWidget {
  final String id;
  final String title;
  const LibraryReadPage({super.key, required this.id, required this.title});
  @override
  State<LibraryReadPage> createState() => _LibraryReadPageState();
}

class _LibraryReadPageState extends State<LibraryReadPage> {
  Map? _d;
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final j = await ApiClient.get('/api/library/${widget.id}');
      setState(() { _d = (j is Map) ? j : null; _loading = false; });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(widget.title)),
      body: _loading
          ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
          : _d == null
              ? const EmptyState(title: '加载失败', icon: Icons.error_outline)
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                  children: [
                    Text('${_d!['title']}', style: const TextStyle(
                        fontSize: 22, height: 1.4,
                        fontWeight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    Text('${_d!['author']} · ${_d!['reads']} 人读过',
                        style: AppText.meta),
                    const SizedBox(height: 24),
                    SelectableText('${_d!['body']}',
                        style: const TextStyle(fontSize: 15, height: 2.0)),
                  ],
                ),
    );
  }
}
