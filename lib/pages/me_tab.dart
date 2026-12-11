/// 我的：资料 / 勋章 / 签到 / 入口
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/models.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/badges.dart';
import '../widgets/glass.dart';
import 'root_page.dart';
import 'badges_page.dart';
import 'avatar_page.dart';
import 'upload_page.dart';
import 'admin_page.dart';
import 'level_page.dart';
import 'tasks_page.dart';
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
  String _avatarUrl = '';
  String _bio = '';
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
          _avatarUrl = '${pf['avatar'] ?? ''}';
          _bio = '${pf['bio'] ?? ''}';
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

  Future<void> _editProfile() async {
    final me = SessionScope.of(context).name ?? '';
    final c = TextEditingController();
    try {
      final pf = await ApiClient.get(
          '/api/profile?name=${Uri.encodeComponent(me)}');
      if (pf is Map) c.text = '${pf['bio'] ?? ''}';
    } catch (_) {}
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('个性签名'),
        content: TextField(controller: c, maxLines: 4,
            decoration: const InputDecoration(
                hintText: '一句话介绍自己（最多 200 字）')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false),
              child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(d, true),
              child: const Text('保存')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ApiClient.post('/api/profile',
          {'name': me, 'bio': c.text.trim().substring(0, c.text.trim().length)});
      _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('签名已保存')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('保存失败：$e')));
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
                    GestureDetector(
                      onTap: () async {
                        await Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => const AvatarPage()));
                        await _load();
                      },
                      child: Stack(clipBehavior: Clip.none, children: [
                        ClipOval(
                          child: SizedBox(
                            width: 60, height: 60,
                            child: _avatarUrl.isEmpty
                                ? Container(
                                    color: const Color(0xFFDCEBEC),
                                    alignment: Alignment.center,
                                    child: Text(
                                        name.isEmpty
                                            ? '?' : name.characters.first,
                                        style: const TextStyle(fontSize: 22,
                                            color: Color(0xFF2E4E50))),
                                  )
                                : Image.network(
                                    ApiClient.mediaUrl(_avatarUrl),
                                    fit: BoxFit.cover,
                                    width: 60, height: 60,
                                    errorBuilder: (c, e, st) => Container(
                                      color: const Color(0xFFDCEBEC),
                                      alignment: Alignment.center,
                                      child: Text(
                                          name.isEmpty
                                              ? '?' : name.characters.first,
                                          style: const TextStyle(fontSize: 22,
                                              color: Color(0xFF2E4E50))),
                                    ),
                                  ),
                          ),
                        ),
                        Positioned(right: -2, bottom: -2,
                          child: Container(
                            width: 20, height: 20,
                            decoration: BoxDecoration(
                              color: const Color(0xFF3E6669),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 1.5),
                            ),
                            child: const Icon(Icons.camera_alt,
                                size: 11, color: Colors.white),
                          ),
                        ),
                      ]),
                    ),
                    const SizedBox(width: 16),
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GestureDetector(
                          onTap: _editProfile,
                          child: Row(children: [
                            Text(name, style: const TextStyle(fontSize: 18,
                                fontWeight: FontWeight.w600)),
                            const SizedBox(width: 6),
                            Icon(Icons.edit_outlined, size: 14,
                                color: Colors.black.withOpacity(.35)),
                          ]),
                        ),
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
                padding: const EdgeInsets.fromLTRB(18, 14, 12, 14),
                child: Row(children: [
                  const Icon(Icons.format_quote, size: 18,
                      color: Color(0x882E4E50)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _bio.isEmpty
                        ? Text('写一句介绍自己的话…',
                            style: TextStyle(fontSize: 12.5,
                                color: Colors.black.withOpacity(.35)))
                        : Text(_bio, style: TextStyle(fontSize: 13,
                            height: 1.6,
                            color: Colors.black.withOpacity(.62))),
                  ),
                  TextButton(
                    onPressed: _editProfile,
                    child: Text(_bio.isEmpty ? '填写' : '编辑',
                        style: const TextStyle(fontSize: 12)),
                  ),
                ]),
              ),
              const SizedBox(height: 14),
              GlassCard(
                onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const BadgesPage())),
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
              GlassCard(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(children: [
                  SwitchListTile(
                    dense: true,
                    secondary: const Icon(Icons.dark_mode_outlined, size: 19),
                    title: const Text('深色模式',
                        style: TextStyle(fontSize: 13.5)),
                    value: session.dark,
                    onChanged: (_) => session.toggleDark(),
                  ),
                  SwitchListTile(
                    dense: true,
                    secondary: const Icon(Icons.data_saver_on_outlined,
                        size: 19),
                    title: const Text('移动数据节省流量',
                        style: TextStyle(fontSize: 13.5)),
                    value: session.saveData,
                    onChanged: (_) => session.toggleSaveData(),
                  ),
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.palette_outlined, size: 19),
                    title: const Text('主题色',
                        style: TextStyle(fontSize: 13.5)),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      for (final e in {
                        'cyan': const Color(0xFF5E8A8D),
                        'ink': const Color(0xFF3A4A4F),
                        'moss': const Color(0xFF4E6B57),
                        'clay': const Color(0xFF8A6A55),
                        'sand': const Color(0xFF8C8371),
                      }.entries)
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
                    ]),
                  ),
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.military_tech_outlined, size: 19),
                    title: const Text('等级与特权',
                        style: TextStyle(fontSize: 13.5)),
                    trailing: const Icon(Icons.chevron_right, size: 16),
                    onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const LevelPage())),
                  ),
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.admin_panel_settings_outlined,
                        size: 19),
                    title: const Text('管理端',
                        style: TextStyle(fontSize: 13.5)),
                    subtitle: Text('输入管理密钥后自动绑定管理员身份',
                        style: TextStyle(fontSize: 11,
                            color: Colors.black45)),
                    trailing: const Icon(Icons.chevron_right, size: 16),
                    onTap: () {
                      // 已记住密钥 → 直接进；否则弹框输入
                      if (session.isAdmin) {
                        Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => AdminPage(
                                adminKey: session.adminKey)));
                        return;
                      }
                      final ctrl = TextEditingController();
                      showDialog<bool>(
                        context: context,
                        builder: (d) => AlertDialog(
                          title: const Text('管理密钥'),
                          content: TextField(
                            controller: ctrl,
                            obscureText: true,
                            decoration: const InputDecoration(
                                hintText: '输入管理密钥'),
                          ),
                          actions: [
                            TextButton(
                                onPressed: () => Navigator.pop(d, false),
                                child: const Text('取消')),
                            FilledButton(
                                onPressed: () => Navigator.pop(d, true),
                                child: const Text('进入')),
                          ],
                        ),
                      ).then((ok) {
                        if (ok == true) {
                          Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) =>
                                  AdminPage(adminKey: ctrl.text.trim())));
                        }
                      });
                    },
                  ),
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.menu_rounded, size: 19),
                    title: const Text('更多功能',
                        style: TextStyle(fontSize: 13.5)),
                    subtitle: Text('插件 / 工坊 / 好友 / 管理都在左上角 ☰',
                        style: TextStyle(fontSize: 11,
                            color: Colors.black.withOpacity(0.4))),
                    trailing: const Icon(Icons.chevron_right, size: 16),
                    onTap: () => rootScaffoldKey.currentState?.openDrawer(),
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
