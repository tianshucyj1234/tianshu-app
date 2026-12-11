/// 收件箱：好友申请 + 未读汇总
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../widgets/post_card.dart';
import 'friends_page.dart';

class InboxPage extends StatefulWidget {
  const InboxPage({super.key});
  @override
  State<InboxPage> createState() => _InboxPageState();
}

class _InboxPageState extends State<InboxPage> {
  List _reqs = [];
  List _notices = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await ApiClient.get('/api/friends/requests');
      final n = await ApiClient.get('/api/notices');
      setState(() {
        _reqs = (r is List) ? r : [];
        _notices = (n is List) ? n : [];
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('收件箱'), actions: [
        IconButton(onPressed: _load, icon: const Icon(Icons.refresh, size: 20)),
      ]),
      body: _loading
          ? const SkeletonList(count: 3)
          : ListView(padding: const EdgeInsets.all(14), children: [
              Card(
                child: ListTile(
                  leading: Badge(
                    isLabelVisible: _reqs.isNotEmpty,
                    label: Text('${_reqs.length}'),
                    child: const Icon(Icons.people_outline),
                  ),
                  title: const Text('好友申请'),
                  subtitle: Text(
                      _reqs.isEmpty ? '没有新申请' : '${_reqs.length} 条待处理',
                      style: AppText.meta),
                  trailing: const Icon(Icons.chevron_right, size: 18),
                  onTap: () async {
                    await Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const FriendsPage()));
                    _load();
                  },
                ),
              ),
              const SizedBox(height: 16),
              Text('最新公告',
                  style: TextStyle(fontSize: 12,
                      color: Colors.black.withOpacity(0.42))),
              const SizedBox(height: 8),
              if (_notices.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 30),
                  child: Center(child: Text('没有公告',
                      style: TextStyle(fontSize: 13,
                          color: Colors.black.withOpacity(0.3)))),
                )
              else
                ..._notices.take(5).map((n) {
                  final m = n as Map;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const Icon(Icons.campaign_outlined, size: 20),
                      title: Text('${m['title'] ?? ''}',
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text('${m['body'] ?? ''}',
                          maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12)),
                    ),
                  );
                }),
            ]),
    );
  }
}
