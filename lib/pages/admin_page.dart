/// 管理端：审批 / 公告 / 帖子
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../widgets/post_card.dart';
import '../widgets/glass.dart';

/// 管理端：版本审批 + 公告 + 帖子管理入口
class AdminPage extends StatefulWidget {
  final String adminKey;
  const AdminPage({super.key, required this.adminKey});
  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> with SingleTickerProviderStateMixin {
  late final TabController _tab = TabController(length: 3, vsync: this);
  List _releases = [];
  List _notices = [];
  List _posts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() { _tab.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await ApiClient.get('/api/releases');
      final n = await ApiClient.get('/api/notices');
      final p = await ApiClient.get('/api/posts');
      setState(() {
        _releases = (r is List) ? r : [];
        _notices = (n is List) ? n : [];
        _posts = (p is List) ? p : [];
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _decide(String id, bool ok) async {
    try {
      await ApiClient.post(
        '/api/releases/$id/${ok ? 'approve' : 'reject'}',
        {},
      );
      _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(ok ? '已通过，到服务器执行 tsupdate 生效' : '已拒绝')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('操作失败：$e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('管理端'),
        bottom: TabBar(controller: _tab, tabs: const [
          Tab(text: '待审版本'), Tab(text: '公告'), Tab(text: '帖子'),
        ]),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh, size: 20)),
        ],
      ),
      body: _loading
          ? const SkeletonList(count: 3)
          : Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
                child: GlassCard(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 18, vertical: 14),
                  child: Row(children: [
                    _stat('待审', '${_releases.where((r) => r is Map && r['status'] == 'pending').length}'),
                    _divider(),
                    _stat('公告', '${_notices.length}'),
                    _divider(),
                    _stat('帖子', '${_posts.length}'),
                  ]),
                ),
              ),
              Expanded(
                child: TabBarView(controller: _tab, children: [
                  _releaseTab(), _noticeTab(), _postTab(),
                ]),
              ),
            ]),
    );
  }

  Widget _stat(String label, String value) {
    return Expanded(child: Column(children: [
      Text(value, style: const TextStyle(fontSize: 19,
          fontWeight: FontWeight.w600, color: AppColor.ink)),
      const SizedBox(height: 3),
      Text(label, style: AppText.meta),
    ]));
  }

  Widget _divider() => Container(
      width: 1, height: 26, color: Colors.black.withOpacity(0.06),
      margin: const EdgeInsets.symmetric(horizontal: 4));

  Widget _releaseTab() {
    final pending = _releases
        .where((r) => r is Map && r['status'] == 'pending').toList();
    if (pending.isEmpty) {
      return const EmptyState(title: '没有待审版本',
          hint: 'Agent 提交更新后会出现在这里',
          icon: Icons.verified_outlined);
    }
    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: pending.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (c, i) {
        final r = pending[i] as Map;
        return GlassCard(
          child: Padding(
            padding: const EdgeInsets.all(0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('v${r['version'] ?? ''}',
                    style: const TextStyle(fontSize: 15,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Text('${r['note'] ?? '无说明'}',
                    style: const TextStyle(fontSize: 13, height: 1.7)),
                const SizedBox(height: 6),
                Text('提交者 ${r['author'] ?? ''}',
                    style: AppText.meta),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(child: OutlinedButton(
                    onPressed: () => _decide('${r['id']}', false),
                    child: const Text('拒绝'),
                  )),
                  const SizedBox(width: 10),
                  Expanded(child: FilledButton(
                    onPressed: () => _decide('${r['id']}', true),
                    child: const Text('通过'),
                  )),
                ]),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _noticeTab() {
    if (_notices.isEmpty) {
      return const EmptyState(title: '还没有公告', icon: Icons.campaign_outlined);
    }
    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: _notices.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (c, i) {
        final n = _notices[i] as Map;
        return Card(
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 8),
            title: Text('${n['title'] ?? ''}'),
            subtitle: Text('${n['body'] ?? ''}',
                maxLines: 2, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12.5)),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline, size: 18),
              onPressed: () async {
                try {
                  await ApiClient.post('/api/notices/${n['id']}', {});
                  _load();
                } catch (_) {}
              },
            ),
          ),
        );
      },
    );
  }

  Widget _postTab() {
    if (_posts.isEmpty) {
      return const EmptyState(title: '还没有帖子', icon: Icons.article_outlined);
    }
    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: _posts.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (c, i) {
        final p = _posts[i] as Map;
        return Card(
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 4),
            title: Text('${p['title'] ?? ''}',
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14)),
            subtitle: Text('${p['author'] ?? ''}',
                style: AppText.meta),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline, size: 18,
                  color: AppColor.danger),
              onPressed: () async {
                try {
                  await ApiClient.post('/api/posts/${p['id']}/delete', {});
                  _load();
                } catch (_) {}
              },
            ),
          ),
        );
      },
    );
  }
}
