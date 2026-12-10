/// 我的：资料 / 勋章 / 签到 / 入口
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/models.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/badges.dart';
import '../widgets/glass.dart';
import 'level_page.dart';
import 'agent_page.dart';
import 'ai_settings_page.dart';
import 'notices_page.dart';
import 'search_page.dart';
import 'my_posts_page.dart';
import 'upload_page.dart';
import 'creator_page.dart';
import 'inbox_page.dart';
import 'friends_page.dart';
import 'plugins_page.dart';
import 'workshop_page.dart';
import 'admin_page.dart';
import 'login_page.dart';

class MeTab extends StatefulWidget {
  const MeTab({super.key});
  @override
  State<MeTab> createState() => _MeTabState();
}

class _MeTabState extends State<MeTab> with AutomaticKeepAliveClientMixin {
  UserLite? _user;
  int _myPosts = 0;
  bool _signed = false;
  int _streak = 0;
  String _title = 'newbie';
  List<String> _medals = const [];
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
      final ck = await ApiClient.get('/api/checkin/status?name=${Uri.encodeComponent(me)}');
      String title = 'newbie';
      List<String> medals = [];
      try {
        final pf = await ApiClient.get('/api/profile?name=${Uri.encodeComponent(me)}');
        if (pf is Map) {
          title = '${pf['title'] ?? 'newbie'}';
          final b = pf['badges'];
          if (b is String) medals = b.split(',').where((x) => x.isNotEmpty).toList();
          if (b is List) medals = b.map((x) => '$x').toList();
        }
      } catch (_) {}
      setState(() {
        _user = hit; _myPosts = mine; _loading = false;
        _title = title; _medals = medals;
        if (ck is Map) {
          _signed = ck['signed'] == true;
          _streak = (ck['streak'] is num) ? (ck['streak'] as num).toInt() : 0;
        }
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _openAdmin(BuildContext context) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.sheet)),
        title: const Text('进入管理端'),
        content: TextField(controller: ctrl, obscureText: true,
            decoration: const InputDecoration(labelText: '管理密钥')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false),
              child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(context, true),
              child: const Text('进入')),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty && context.mounted) {
      Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => AdminPage(adminKey: ctrl.text.trim())));
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final session = SessionScope.of(context);
    final name = session.name ?? '';
    return Scaffold(
      backgroundColor: Colors.transparent,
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
                        Row(children: [
                          TitleChip(title: _title),
                          const SizedBox(width: 8),
                          Text('${_user?.xp ?? 0} 经验',
                              style: TextStyle(fontSize: 12,
                                  color: Colors.black.withOpacity(0.45))),
                        ]),
                        const SizedBox(height: 6),
                        Text(
                          '编号 ${_user?.no ?? '-'} · 发过 $_myPosts 帖 · 连续签到 $_streak 天',
                          style: TextStyle(fontSize: 11.5,
                              color: Colors.black.withOpacity(0.4)),
                        ),
                      ],
                    )),
                  ]),
                ),
              ),
              const SizedBox(height: 14),
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Text('勋章墙',
                          style: TextStyle(fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.black.withOpacity(0.6))),
                      const Spacer(),
                      Text('${_medals.length} 枚', style: AppText.meta),
                    ]),
                    const SizedBox(height: 14),
                    MedalRow(ids: _medals),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(height: 48,
                child: FilledButton(
                  onPressed: _signed ? null : () async {
                    final me = SessionScope.of(context).name ?? '';
                    try {
                      final r = await ApiClient.post('/api/checkin', {'name': me});
                      if (r is Map) {
                        setState(() {
                          _signed = true;
                          _streak = (r['streak'] is num)
                              ? (r['streak'] as num).toInt() : _streak;
                        });
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text(r['already'] == true
                                  ? '今天已经签过了'
                                  : '签到成功 · 经验 +${r['gained']}')));
                        }
                      }
                      _load();
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('签到失败：$e')));
                      }
                    }
                  },
                  child: Text(_signed
                      ? '今天已签到 · 连续 $_streak 天'
                      : '签到领经验'),
                )),
              const SizedBox(height: 14),
              Card(
                child: Column(children: [
                  ListTile(
                    leading: const Icon(Icons.article_outlined),
                    title: const Text('我的帖子'),
                    trailing: Text('$_myPosts',
                        style: TextStyle(color: Colors.black.withOpacity(0.4))),
                    onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const MyListPage())),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.star_outline),
                    title: const Text('我的收藏'),
                    trailing: const Icon(Icons.chevron_right, size: 18),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const MyListPage(favorites: true))),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.palette_outlined),
                    title: const Text('主题色'),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      for (final e in {
                        'cyan': const Color(0xFF5E8A8D),
                        'ink': const Color(0xFF3A4A4F),
                        'moss': const Color(0xFF4E6B57),
                        'clay': const Color(0xFF8A6A55),
                        'sand': const Color(0xFF8C8371),
                      }.entries) ...[
                        GestureDetector(
                          onTap: () => session.setAccent(e.key),
                          child: Container(
                            width: 22, height: 22,
                            margin: const EdgeInsets.only(left: 8),
                            decoration: BoxDecoration(
                              color: e.value, shape: BoxShape.circle,
                              border: Border.all(
                                color: session.accent == e.key
                                    ? Colors.black87 : Colors.transparent,
                                width: 1.6),
                            ),
                          ),
                        ),
                      ],
                    ]),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(Icons.data_saver_on_outlined),
                    title: const Text('移动数据下节省流量'),
                    subtitle: Text('自动压缩图片、限制视频时长',
                        style: TextStyle(fontSize: 11.5,
                            color: Colors.black.withOpacity(0.35))),
                    value: session.saveData,
                    onChanged: (_) => session.toggleSaveData(),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(Icons.dark_mode_outlined),
                    title: const Text('深色模式'),
                    value: session.dark,
                    onChanged: (_) => session.toggleDark(),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.inbox_outlined),
                    title: const Text('收件箱'),
                    trailing: const Icon(Icons.chevron_right, size: 18),
                    onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const InboxPage())),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.brush_outlined),
                    title: const Text('创作者中心'),
                    trailing: const Icon(Icons.chevron_right, size: 18),
                    onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const CreatorPage())),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.cloud_upload_outlined),
                    title: const Text('上传图片 / 视频'),
                    trailing: const Icon(Icons.chevron_right, size: 18),
                    onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const UploadPage())),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.people_outline),
                    title: const Text('好友'),
                    trailing: const Icon(Icons.chevron_right, size: 18),
                    onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const FriendsPage())),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.extension_outlined),
                    title: const Text('插件中心'),
                    subtitle: Text('本地插件与服务器插件',
                        style: TextStyle(fontSize: 11.5,
                            color: Colors.black.withOpacity(0.35))),
                    trailing: const Icon(Icons.chevron_right, size: 18),
                    onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const PluginsPage())),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.sports_esports_outlined),
                    title: const Text('创意工坊'),
                    trailing: const Icon(Icons.chevron_right, size: 18),
                    onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const WorkshopPage())),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.admin_panel_settings_outlined),
                    title: const Text('管理端'),
                    subtitle: Text('版本审批 / 公告 / 帖子',
                        style: TextStyle(fontSize: 11.5,
                            color: Colors.black.withOpacity(0.35))),
                    trailing: const Icon(Icons.chevron_right, size: 18),
                    onTap: () => _openAdmin(context),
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
                    title: const Text('AI Agent'),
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
