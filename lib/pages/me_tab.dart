import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/models.dart';
import '../core/session.dart';
import '../core/theme.dart';
import 'level_page.dart';
import 'agent_page.dart';
import 'ai_settings_page.dart';
import 'notices_page.dart';
import 'search_page.dart';
import 'login_page.dart';

class MeTab extends StatefulWidget {
  const MeTab({super.key});
  @override
  State<MeTab> createState() => _MeTabState();
}

class _MeTabState extends State<MeTab> with AutomaticKeepAliveClientMixin {
  UserLite? _user;
  int _myPosts = 0;
  bool _loading = true;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final me = SessionScope.of(context).name ?? '';
    try {
      final raw = await ApiClient.get('/api/users?q=${Uri.encodeComponent(me)}');
      UserLite? hit;
      if (raw is List) {
        for (final x in raw) {
          if (x is Map && x['name'] == me) hit = UserLite.fromJson(x);
        }
      }
      final ps = await ApiClient.get('/api/posts');
      final mine = Post.listFrom(ps).where((p) => p.author == me).length;
      setState(() { _user = hit; _myPosts = mine; _loading = false; });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final session = SessionScope.of(context);
    final name = session.name ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('我的'), actions: [
        IconButton(onPressed: _load, icon: const Icon(Icons.refresh, size: 20)),
      ]),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.all(16), children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(children: [
                    CircleAvatar(radius: 30,
                      child: Text(name.isEmpty ? '?' : name.characters.first,
                          style: const TextStyle(fontSize: 22))),
                    const SizedBox(width: 16),
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: const TextStyle(fontSize: 18,
                            fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        Text(
                          '经验 ${_user?.xp ?? 0} · 编号 ${_user?.no ?? '-'} · 发过 $_myPosts 帖',
                          style: TextStyle(fontSize: 12.5,
                              color: Colors.black.withOpacity(0.45)),
                        ),
                      ],
                    )),
                  ]),
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: Column(children: [
                  ListTile(
                    leading: const Icon(Icons.article_outlined),
                    title: const Text('我的帖子'),
                    trailing: Text('$_myPosts',
                        style: TextStyle(color: Colors.black.withOpacity(0.4))),
                    onTap: () {},
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.star_outline),
                    title: const Text('我的收藏'),
                    trailing: const Icon(Icons.chevron_right, size: 18),
                    onTap: () {},
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.campaign_outlined),
                    title: const Text('公告'),
                    trailing: const Icon(Icons.chevron_right, size: 18),
                    onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const NoticesPage())),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.search),
                    title: const Text('搜索'),
                    trailing: const Icon(Icons.chevron_right, size: 18),
                    onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const SearchPage())),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.auto_awesome_outlined),
                    title: const Text('Agent 助手'),
                    subtitle: Text('让它替你干活',
                        style: TextStyle(fontSize: 11.5,
                            color: Colors.black.withOpacity(0.35))),
                    trailing: const Icon(Icons.chevron_right, size: 18),
                    onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const AgentPage())),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.key_outlined),
                    title: const Text('AI 接入'),
                    subtitle: Text('配置你自己的模型 Key',
                        style: TextStyle(fontSize: 11.5,
                            color: Colors.black.withOpacity(0.35))),
                    trailing: const Icon(Icons.chevron_right, size: 18),
                    onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const AiSettingsPage())),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.emoji_events_outlined),
                    title: const Text('排行榜'),
                    trailing: const Icon(Icons.chevron_right, size: 18),
                    onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const LevelPage())),
                  ),
                ]),
              ),
              const SizedBox(height: 22),
              SizedBox(height: 48,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await session.signOut();
                    if (context.mounted) {
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const LoginPage()),
                        (r) => false);
                    }
                  },
                  icon: const Icon(Icons.logout, size: 18),
                  label: const Text('退出登录'),
                )),
              const SizedBox(height: 14),
              Center(child: Text('天枢论坛 v1.1 · 原生版',
                  style: TextStyle(fontSize: 11.5,
                      color: Colors.black.withOpacity(0.28)))),
            ]),
    );
  }
}
