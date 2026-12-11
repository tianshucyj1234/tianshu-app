/// 好友申请与列表
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/toast.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/post_card.dart';
import 'user_page.dart';

class FriendsPage extends StatefulWidget {
  const FriendsPage({super.key});
  @override
  State<FriendsPage> createState() => _FriendsPageState();
}

class _FriendsPageState extends State<FriendsPage> {
  List _reqs = [];
  List _friends = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await ApiClient.get('/api/friends/requests');
      final f = await ApiClient.get('/api/friends/list');
      setState(() {
        _reqs = (r is List) ? r : [];
        _friends = (f is List) ? f : [];
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _accept(String name) async {
    try {
      final me = SessionScope.of(context).name ?? '';
      await ApiClient.post('/api/friends/accept',
          {'from_user': me, 'to_user': name, 'name': name});
      _load();
    } catch (_) {
      if (mounted) showFail(context, '通过');
    }
  }

  Future<void> _reject(String name) async {
    try {
      await ApiClient.post('/api/friends/reject', {'name': name});
      _load();
    } catch (_) {
      if (mounted) showFail(context, '拒绝');
    }
  }

  Future<void> _addDialog() async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('添加好友'),
        content: TextField(
          controller: c,
          decoration: const InputDecoration(hintText: '输入用户名或编号（数字）'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false),
              child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(d, true),
              child: const Text('发送申请')),
        ],
      ),
    );
    if (ok != true) return;
    final name = c.text.trim();
    if (name.isEmpty) return;
    try {
      final me = SessionScope.of(context).name ?? '';
      await ApiClient.post('/api/friends/request',
          {'from_user': me, 'to_user': name});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('已向 $name 发送申请')));
      _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('失败：${e.message}')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('失败：$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('好友'), actions: [
        IconButton(
          tooltip: '添加好友',
          icon: const Icon(Icons.person_add_alt, size: 20),
          onPressed: _addDialog,
        ),
        IconButton(onPressed: _load, icon: const Icon(Icons.refresh, size: 20)),
      ]),
      body: _loading
          ? const SkeletonList(count: 3)
          : ListView(padding: const EdgeInsets.all(14), children: [
              if (_reqs.isNotEmpty) ...[
                Text('待处理申请',
                    style: TextStyle(fontSize: 12,
                        color: Colors.black.withOpacity(0.42))),
                const SizedBox(height: 8),
                ..._reqs.map((r) {
                  final m = r as Map;
                  final who = '${m['from_user'] ?? m['from'] ?? m['name'] ?? ''}';
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(child: Text(
                          who.isEmpty ? '?' : who.characters.first,
                          style: const TextStyle(fontSize: 13))),
                      title: Text(who),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () => _reject(who)),
                        IconButton.filled(
                          icon: const Icon(Icons.check, size: 18),
                          onPressed: () => _accept(who)),
                      ]),
                    ),
                  );
                }),
                const SizedBox(height: 18),
              ],
              Text('我的好友',
                  style: TextStyle(fontSize: 12,
                      color: Colors.black.withOpacity(0.42))),
              const SizedBox(height: 8),
              if (_friends.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 40),
                  child: Center(child: Text('还没有好友',
                      style: TextStyle(fontSize: 13,
                          color: Colors.black.withOpacity(0.3)))),
                )
              else
                ..._friends.map((f) {
                  final m = f as Map;
                  final who = '${m['name'] ?? m['friend'] ?? ''}';
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(child: Text(
                          who.isEmpty ? '?' : who.characters.first,
                          style: const TextStyle(fontSize: 13))),
                      title: Text(who),
                      trailing: const Icon(Icons.chevron_right, size: 18),
                      onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => UserPage(name: who))),
                    ),
                  );
                }),
            ]),
    );
  }
}
