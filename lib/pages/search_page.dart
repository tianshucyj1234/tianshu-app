/// 搜索帖子与用户
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/post_card.dart';
import 'post_page.dart';
import 'user_page.dart';

class SearchPage extends StatefulWidget {
  final String initialQuery;
  const SearchPage({super.key, this.initialQuery = ''});
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  static const _hKey = 'search_history';
  List<String> _history = [];

  Future<void> _loadHistory() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final raw = sp.getString(_hKey);
      if (raw == null) return;
      final arr = jsonDecode(raw);
      if (arr is List && mounted) {
        setState(() => _history = arr.map((e) => '$e').toList());
      }
    } catch (_) {}
  }

  Future<void> _pushHistory(String q) async {
    final t = q.trim();
    if (t.isEmpty) return;
    final l = [t, ..._history.where((x) => x != t)].take(12).toList();
    setState(() => _history = l);
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setString(_hKey, jsonEncode(l));
    } catch (_) {}
  }

  Future<void> _clearHistory() async {
    setState(() => _history = []);
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.remove(_hKey);
    } catch (_) {}
  }

  final _q = TextEditingController();
  List<Post> _posts = const [];
  List<UserLite> _users = const [];
  bool _loading = false;
  bool _done = false;

  @override
  void dispose() { _q.dispose(); super.dispose(); }

  Future<void> _run() async {
    _pushHistory(_q.text);
    final kw = _q.text.trim();
    if (kw.isEmpty) return;
    setState(() { _loading = true; _done = false; });
    try {
      final ps = await ApiClient.get('/api/posts');
      final all = Post.listFrom(ps).where((p) =>
          p.title.contains(kw) || p.body.contains(kw)).toList();
      final us = await ApiClient.get('/api/users?q=${Uri.encodeComponent(kw)}');
      final list = (us is List)
          ? us.whereType<Map>().map(UserLite.fromJson)
              .where((u) => u.name.contains(kw)).toList()
          : <UserLite>[];
      setState(() {
        _posts = all;
        _users = list;
        _loading = false;
        _done = true;
      });
    } catch (_) {
      setState(() { _loading = false; _done = true; });
    }
  }

  @override
  /// 搜索历史
  Widget _historyCard() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text('最近搜索', style: TextStyle(fontSize: 11.5,
                color: Colors.black.withOpacity(.42))),
            const Spacer(),
            GestureDetector(
              onTap: _clearHistory,
              child: Text('清空', style: TextStyle(fontSize: 11.5,
                  color: Colors.black.withOpacity(.42))),
            ),
          ]),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: _history.map((h) =>
            GestureDetector(
              onTap: () { _q.text = h; _run(); },
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(.85),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.black.withOpacity(.06)),
                ),
                child: Text(h, style: const TextStyle(fontSize: 12)),
              ),
            )).toList()),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery.isNotEmpty) _q.text = widget.initialQuery;
    _loadHistory();
  }

  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('搜索')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
          child: Row(children: [
            Expanded(child: TextField(
              controller: _q,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _run(),
              decoration: InputDecoration(
                hintText: '搜帖子、用户（数字=按编号）',
                isDense: true,
                fillColor: Colors.white,
                prefixIcon: const Icon(Icons.search, size: 18),
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: const BorderSide(color: AppColor.line)),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: const BorderSide(color: AppColor.line)),
              ),
            )),
            const SizedBox(width: 8),
            FilledButton(onPressed: _loading ? null : _run,
                child: const Text('搜索')),
          ]),
        ),
        if (_loading) const LinearProgressIndicator(minHeight: 2),
        if (!_loading && _history.isNotEmpty) _historyCard(),
        Expanded(
          child: !_done
              ? Center(child: Text('输入关键词开始搜索',
                  style: TextStyle(fontSize: 13,
                      color: Colors.black.withOpacity(0.35))))
              : ListView(padding: const EdgeInsets.fromLTRB(14, 6, 14, 20),
                  children: [
                    if (_users.isNotEmpty) ...[
                      Text('用户', style: TextStyle(fontSize: 12,
                          color: Colors.black.withOpacity(0.4))),
                      const SizedBox(height: 8),
                      ..._users.map((u) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(child: Text(
                              u.name.isEmpty ? '?' : u.name.characters.first,
                              style: const TextStyle(fontSize: 13))),
                          title: Text(u.name),
                          trailing: const Icon(Icons.chevron_right, size: 18),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => UserPage(name: u.name))),
                        ),
                      )),
                      const SizedBox(height: 16),
                    ],
                    if (_posts.isNotEmpty) ...[
                      Text('帖子', style: TextStyle(fontSize: 12,
                          color: Colors.black.withOpacity(0.4))),
                      const SizedBox(height: 8),
                      ..._posts.map((p) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: PostCard(post: p,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => PostPage(post: p)))),
                      )),
                    ],
                    if (_users.isEmpty && _posts.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 40),
                        child: Center(child: Text('没找到相关内容',
                            style: TextStyle(fontSize: 13,
                                color: Colors.black.withOpacity(0.3)))),
                      ),
                  ]),
        ),
      ]),
    );
  }
}
