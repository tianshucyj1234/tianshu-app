/// 会话列表（含搜索与加好友入口）
import 'dart:async';
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/post_card.dart';
import 'chat_page.dart';
import 'friends_page.dart';
import 'mentions_page.dart';

class MessagesTab extends StatefulWidget {
  const MessagesTab({super.key});
  @override
  State<MessagesTab> createState() => _MessagesTabState();
}

class _Conv {
  final String id;
  final String name;
  final int unread;
  const _Conv(this.id, this.name, this.unread);
}

class _MessagesTabState extends State<MessagesTab>
    with AutomaticKeepAliveClientMixin {
  List<_Conv> _convs = const [];
  bool _loading = true;
  String? _err;
  final _q = TextEditingController();
  String _kw = '';
  Timer? _autoTimer;
  int _mentionUnread = 0;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
    // 每 12 秒自动刷新会话列表：别人新建的会话也能出现
    _autoTimer = Timer.periodic(const Duration(seconds: 12), (_) {
      if (mounted) _load(silent: true);
    });
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    super.dispose();
  }

  @override
  void dispose() { _q.dispose(); super.dispose(); }

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() { _loading = true; _err = null; });
    try {
      final me = SessionScope.of(context).name ?? '';
      final j = await ApiClient.get(
          '/api/convs?member=${Uri.encodeComponent(me)}');
      final list = <_Conv>[];
      if (j is List) {
        for (final e in j) {
          final m = e as Map;
          list.add(_Conv('${m['id']}', '${m['name'] ?? '会话'}',
              (m['unread'] is num) ? (m['unread'] as num).toInt() : 0));
        }
      }
      try {
        final me = SessionScope.of(context).name ?? '';
        final mn = await ApiClient.get(
            '/api/mentions?me=${Uri.encodeComponent(me)}');
        if (mn is Map && mn['unread'] is num) {
          setState(() => _mentionUnread = (mn['unread'] as num).toInt());
        }
      } catch (_) {}
      setState(() { _convs = list; _loading = false; });
    } on ApiException catch (e) {
      setState(() { _err = e.message; _loading = false; });
    } catch (_) {
      setState(() { _err = '加载失败'; _loading = false; });
    }
  }

  List<_Conv> get _shown {
    if (_kw.isEmpty) return _convs;
    return _convs.where((c) => c.name.contains(_kw)).toList();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('消息'),
        actions: [
          IconButton(
            tooltip: '添加好友',
            icon: const Icon(Icons.person_add_alt, size: 20),
            onPressed: () async {
              await Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const FriendsPage()));
              _load();
            },
          ),
          IconButton(onPressed: _load,
              icon: const Icon(Icons.refresh, size: 20)),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
          child: TextField(
            controller: _q,
            onChanged: (v) => setState(() => _kw = v.trim()),
            style: const TextStyle(fontSize: 13.5),
            decoration: InputDecoration(
              hintText: '搜索会话',
              prefixIcon: const Icon(Icons.search, size: 18),
              suffixIcon: _kw.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close, size: 16),
                      onPressed: () {
                        _q.clear();
                        setState(() => _kw = '');
                      },
                    ),
            ),
          ),
        ),
        if (_mentionUnread > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
            child: InkWell(
              onTap: () async {
                await Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const MentionsPage()));
                _load();
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFC0392B).withOpacity(.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(children: [
                  const Icon(Icons.alternate_email,
                      size: 17, color: Color(0xFFC0392B)),
                  const SizedBox(width: 10),
                  Text('$_mentionUnread 个人提到了你',
                      style: const TextStyle(fontSize: 13,
                          color: Color(0xFFC0392B))),
                  const Spacer(),
                  const Icon(Icons.chevron_right, size: 16,
                      color: Color(0xFFC0392B)),
                ]),
              ),
            ),
          ),
        Expanded(child: _body()),
      ]),
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(strokeWidth: 2));
    }
    if (_err != null) return ErrorState(message: _err!, onRetry: _load);
    final shown = _shown;
    if (shown.isEmpty) {
      return const EmptyState(
        title: '还没有会话',
        hint: '点右上角加好友，开始聊天',
        icon: Icons.forum_outlined,
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
        itemCount: shown.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (c, i) {
          final cv = shown[i];
          return Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: const Color(0xFFDCEBEC),
                child: Text(cv.name.isEmpty ? '?' : cv.name.characters.first,
                    style: const TextStyle(fontSize: 15,
                        color: Color(0xFF2E4E50))),
              ),
              title: Text(cv.name, style: const TextStyle(fontSize: 14.5)),
              subtitle: Text('点开继续聊天', style: AppText.meta),
              trailing: cv.unread > 0
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFC0392B),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text('${cv.unread}',
                          style: const TextStyle(fontSize: 10,
                              color: Colors.white)),
                    )
                  : const Icon(Icons.chevron_right, size: 18),
              onTap: () async {
                await Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) =>
                        ChatPage(convId: cv.id, title: cv.name)));
                _load();
              },
            ),
          );
        },
      ),
    );
  }
}
