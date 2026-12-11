/// 管理端：概览 / 内容 / 公告 / 版本 / 用户 / 媒体 / 工坊
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';
import '../widgets/post_card.dart';

class AdminPage extends StatefulWidget {
  final String adminKey;
  const AdminPage({super.key, required this.adminKey});
  @override
  State<AdminPage> createState() => _AdminPageState();
}

const adminSectionStyle = TextStyle(fontSize: 12, height: 1.4,
    letterSpacing: .6, fontWeight: FontWeight.w600, color: Color(0x8A000000));

class _AdminPageState extends State<AdminPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tab = TabController(length: 6, vsync: this);

  List _posts = [];
  List _notices = [];
  List _releases = [];
  List _users = [];
  List _media = [];
  List _workshop = [];
  List _lib = [];
  List _mk = [];
  bool _loading = true;
  String? _err;

  Map<String, String> get _h => {'X-Deploy-Key': widget.adminKey};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bindMe());
    _load();
  }

  /// 登录管理端后，把当前账号绑定为管理员并授予「管理者」称号
  Future<void> _bindMe() async {
    final me = SessionScope.of(context).name;
    if (me == null || me.isEmpty) return;
    try {
      await SessionScope.of(context).setAdminKey(widget.adminKey);
      await ApiClient.post('/api/admin/bind',
          {'name': me, 'scope': 'all'}, headers: _h);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('已绑定管理员身份，称号：管理者')));
    } catch (_) {
      // 密钥不对时不打扰用户
    }
  }

  @override
  void dispose() { _tab.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() { _loading = true; _err = null; });
    try {
      final r = await Future.wait([
        ApiClient.get('/api/posts?limit=100'),
        ApiClient.get('/api/notices'),
        ApiClient.get('/api/releases'),
        ApiClient.get('/api/users'),
        ApiClient.get('/api/media'),
        ApiClient.get('/api/workshop'),
        ApiClient.get('/api/library?status=pending'),
        ApiClient.get('/api/market?status=pending'),
      ]);
      setState(() {
        _posts = (r[0] is List) ? r[0] : [];
        _notices = (r[1] is List) ? r[1] : [];
        _releases = (r[2] is List) ? r[2] : [];
        _users = (r[3] is List) ? r[3] : [];
        _media = (r[4] is List) ? r[4] : [];
        _workshop = (r[5] is List) ? r[5] : [];
        _lib = (r[6] is List) ? r[6] : [];
        _mk = (r[7] is List) ? r[7] : [];
        _loading = false;
      });
    } on ApiException catch (e) {
      setState(() { _err = e.message; _loading = false; });
    } catch (e) {
      setState(() { _err = '$e'; _loading = false; });
    }
  }

  Future<void> _run(Future<void> Function() action, String okMsg) async {
    try {
      await action();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(okMsg)));
      _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('失败：${e.message}')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('失败：$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('管理端'),
        actions: [
          TextButton(
            onPressed: () async {
              final c = TextEditingController();
              final ok = await showDialog<bool>(
                context: context,
                builder: (d) => AlertDialog(
                  title: const Text('更换管理密钥'),
                  content: TextField(controller: c,
                      decoration: const InputDecoration(
                          hintText: '输入新的管理密钥')),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(d, false),
                        child: const Text('取消')),
                    FilledButton(onPressed: () => Navigator.pop(d, true),
                        child: const Text('确定')),
                  ],
                ),
              );
              if (ok == true && c.text.trim().isNotEmpty) {
                await SessionScope.of(context).setAdminKey(c.text.trim());
                if (!context.mounted) return;
                Navigator.of(context).pushReplacement(MaterialPageRoute(
                    builder: (_) => AdminPage(adminKey: c.text.trim())));
              }
            },
            child: const Text('更换密钥',
                style: TextStyle(fontSize: 12.5)),
          ),
        ],
        actions: [
          IconButton(onPressed: _load,
              icon: const Icon(Icons.refresh, size: 20)),
        ],
        bottom: TabBar(
          controller: _tab,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelStyle: const TextStyle(fontSize: 13),
          tabs: const [
            Tab(text: '概览'),
            Tab(text: '帖子'),
            Tab(text: '公告'),
            Tab(text: '版本'),
            Tab(text: '用户'),
            Tab(text: '审核'),
          ],
        ),
      ),
      body: _loading
          ? const SkeletonList(count: 3)
          : _err != null
              ? ErrorState(message: _err!, onRetry: _load)
              : TabBarView(controller: _tab, children: [
                  _overview(),
                  _postsTab(),
                  _noticesTab(),
                  _releasesTab(),
                  _usersTab(),
                  _reviewTab(),
                ]),
    );
  }

  // ── 概览 ──
  Widget _overview() {
    final pendingR = _releases
        .where((r) => r is Map && '${r['status']}' == 'pending').length;
    return ListView(padding: const EdgeInsets.all(16), children: [
      GlassCard(
        child: Row(children: [
          _stat('${_users.length}', '用户'),
          _div(''),
          _stat('${_posts.length}', '帖子'),
          _div(''),
          _stat('$pendingR', '待审版本'),
        ]),
      ),
      const SizedBox(height: 14),
      GlassCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('快捷操作', style: TextStyle(fontSize: 13.5,
              fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          Wrap(spacing: 10, runSpacing: 10, children: [
            _quick('发公告', Icons.campaign_outlined, _addNotice),
            _quick('清空公告', Icons.delete_sweep_outlined, () async {
              for (final n in List.of(_notices)) {
                await ApiClient.delete('/api/notices/${(n as Map)['id']}',
                    headers: _h).catchError((_) => null);
              }
              _load();
            }),
            _quick('发起活动', Icons.event_available_outlined, _addEvent),
            _quick('邀请码', Icons.vpn_key_outlined, _invitePanel),
            _quick('活动评奖', Icons.emoji_events_outlined, _awardPanel),
            _quick('接力审核', Icons.gesture, _relayReviewPanel),
            _quick('刷新全部', Icons.refresh, _load),
          ]),
        ]),
      ),
      const SizedBox(height: 14),
      GlassCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('危险操作', style: TextStyle(fontSize: 13.5,
              fontWeight: FontWeight.w600, color: Color(0xFFC0392B))),
          const SizedBox(height: 10),
          Text('以下操作不可撤销，请谨慎',
              style: TextStyle(fontSize: 11.5,
                  color: Colors.black.withOpacity(.42))),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFC0392B),
                side: const BorderSide(color: Color(0xFFC0392B))),
            onPressed: () async {
              final ok = await _confirm('确认清空全部数据？将删除所有帖子与公告。');
              if (!ok) return;
              await _run(
                  () => ApiClient.post('/api/admin/wipe', {}, headers: _h),
                  '已清空');
            },
            icon: const Icon(Icons.warning_amber_outlined, size: 17),
            label: const Text('清空数据'),
          ),
        ]),
      ),
    ]);
  }

  Future<void> _relayReviewPanel() async {
    List items = const [];
    try {
      final j = await ApiClient.get('/api/relay/pending', headers: _h);
      if (j is List) items = j;
    } catch (_) {}
    if (!mounted) return;
    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('没有待审核的接力主题')));
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Text('待审核的接力主题',
                style: TextStyle(fontSize: 15,
                    fontWeight: FontWeight.w600)),
          ),
          ...items.map((e) {
            final m = e as Map;
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                title: Text('${m['title']}'),
                subtitle: Text(
                    '发起人 ${m['owner'] ?? '匿名'} · 每人 ${m['per_limit']} 笔'
                    ' · 奖励 ${m['reward'] ?? 0} 积分',
                    style: const TextStyle(fontSize: 11)),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  TextButton(
                    onPressed: () async {
                      await ApiClient.post(
                          '/api/relay/${m['id']}/review',
                          {'action': 'reject'}, headers: _h);
                      if (ctx.mounted) Navigator.pop(ctx);
                      _relayReviewPanel();
                    },
                    child: const Text('驳回', style: TextStyle(fontSize: 12)),
                  ),
                  FilledButton(
                    onPressed: () async {
                      await ApiClient.post(
                          '/api/relay/${m['id']}/review',
                          {'action': 'approve'}, headers: _h);
                      if (ctx.mounted) Navigator.pop(ctx);
                      _relayReviewPanel();
                    },
                    child: const Text('通过', style: TextStyle(fontSize: 12)),
                  ),
                ]),
              ),
            );
          }),
        ],
      ),
    );
  }

  Future<void> _awardPanel() async {
    List events = const [];
    try {
      final j = await ApiClient.get('/api/events');
      if (j is List) events = j;
    } catch (_) {}
    if (!mounted) return;
    if (events.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('还没有活动，先去发起一个')));
      return;
    }
    final pick = await showDialog<Map>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('选择要评奖的活动'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: events.map((e) {
              final m = e as Map;
              final closed = '${m['status']}' != 'open';
              return ListTile(
                title: Text('${m['title']}',
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                    '奖励 ${m['reward'] ?? 0} 积分 · '
                    '${closed ? '已结束' : '进行中'}',
                    style: const TextStyle(fontSize: 11)),
                onTap: closed ? null : () => Navigator.pop(ctx, m),
              );
            }).toList(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx),
              child: const Text('取消')),
        ],
      ),
    );
    if (pick == null) return;
    final ok = await _confirm(
        '结束「${pick['title']}」并按评分发奖？\n第1名 3 倍、第2名 2 倍、其余 1 倍，不可撤销。');
    if (!ok) return;
    await _run(
        () => ApiClient.post('/api/events/${pick['id']}/award', {},
            headers: _h),
        '已评奖并发放积分');
  }

  Future<void> _invitePanel() async {
    final c = TextEditingController(text: '斗转星横共此清光');
    final note = TextEditingController(text: '创始邀请码');
    final list = await ApiClient.get('/api/invite/list', headers: _h)
        .catchError((_) => <dynamic>[]);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('邀请码'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              ...((list is List) ? list : []).map((e) {
                final m = e as Map;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                      '${m['code']}  · 用了 ${m['uses'] ?? 0} 次'
                      '${(m['max_uses'] ?? 0) == 0 ? '（不限）' : ''}',
                      style: const TextStyle(fontSize: 12)),
                );
              }),
              const SizedBox(height: 12),
              TextField(controller: c,
                  decoration: const InputDecoration(hintText: '新的邀请码（汉字）')),
              const SizedBox(height: 10),
              TextField(controller: note,
                  decoration: const InputDecoration(hintText: '备注')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx),
              child: const Text('关闭')),
          FilledButton(
            onPressed: () async {
              await _run(
                  () => ApiClient.post('/api/invite/create', {
                        'code': c.text.trim(),
                        'note': note.text.trim(),
                        'max_uses': 0,
                      }, headers: _h),
                  '邀请码已创建');
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('创建'),
          ),
        ],
      ),
    );
  }

  Future<void> _addEvent() async {
    final t = TextEditingController();
    final d = TextEditingController();
    final p = TextEditingController(text: '线上');
    final cap = TextEditingController(text: '0');
    final reward = TextEditingController(text: '0');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('发起活动'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: t,
                decoration: const InputDecoration(hintText: '活动标题')),
            const SizedBox(height: 10),
            TextField(controller: d, maxLines: 3,
                decoration: const InputDecoration(hintText: '活动说明')),
            const SizedBox(height: 10),
            TextField(controller: p,
                decoration: const InputDecoration(hintText: '地点（线上/线下）')),
            const SizedBox(height: 10),
            TextField(controller: cap, keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                    hintText: '人数上限（0 = 不限）')),
            const SizedBox(height: 10),
            TextField(controller: reward, keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                    hintText: '奖励积分（绘画活动用）')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false),
              child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true),
              child: const Text('发布')),
        ],
      ),
    );
    if (ok != true || t.text.trim().isEmpty) return;
    await _run(
        () => ApiClient.post('/api/events', {
              'title': t.text.trim(),
              'desc': d.text.trim(),
              'place': p.text.trim(),
              'start_ts': 0,
              'end_ts': 0,
              'cap': int.tryParse(cap.text.trim()) ?? 0,
              'reward': int.tryParse(reward.text.trim()) ?? 0,
            }, headers: _h),
        '活动已发布');
  }

  Widget _stat(String v, String l) => Expanded(
        child: Column(children: [
          Text(v, style: const TextStyle(fontSize: 20,
              fontWeight: FontWeight.w600)),
          const SizedBox(height: 3),
          Text(l, style: AppText.meta),
        ]),
      );

  Widget _div(String _) => Container(
      width: 1, height: 26, color: Colors.black.withOpacity(.07),
      margin: const EdgeInsets.symmetric(horizontal: 6));

  Widget _quick(String label, IconData icon, VoidCallback onTap) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 16),
      label: Text(label, style: const TextStyle(fontSize: 12.5)),
    );
  }

  // ── 帖子 ──
  Widget _postsTab() {
    if (_posts.isEmpty) {
      return const EmptyState(title: '没有帖子', icon: Icons.article_outlined);
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _posts.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (c, i) {
        final p = _posts[i] as Map;
        return GlassCard(
          padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
          child: Row(children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${p['title']}',
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text('${p['author']} · ${p['board']}',
                      style: AppText.meta),
                ],
              ),
            ),
            IconButton(
              tooltip: '置顶/取消',
              icon: const Icon(Icons.push_pin_outlined, size: 18),
              onPressed: () async {
                final pinned = '${p['pinned']}' == '1';
                await _run(
                    () => ApiClient.post('/api/posts/pin',
                        {'id': p['id'], 'pinned': !pinned}, headers: _h),
                    pinned ? '已取消置顶' : '已置顶');
              },
            ),
            IconButton(
              tooltip: '删除',
              icon: const Icon(Icons.delete_outline, size: 19,
                  color: Color(0xFFC0392B)),
              onPressed: () async {
                final ok = await _confirm('删除这条帖子？');
                if (!ok) return;
                await _run(
                    () => ApiClient.delete('/api/posts/${p['id']}',
                        headers: _h),
                    '已删除');
              },
            ),
          ]),
        );
      },
    );
  }

  // ── 公告 ──
  Widget _noticesTab() {
    return ListView(padding: const EdgeInsets.all(16), children: [
      SizedBox(
        height: 46,
        child: FilledButton.icon(
          onPressed: _addNotice,
          icon: const Icon(Icons.add, size: 18),
          label: const Text('发布公告'),
        ),
      ),
      const SizedBox(height: 16),
      if (_notices.isEmpty)
        const EmptyState(title: '还没有公告', icon: Icons.campaign_outlined)
      else
        ..._notices.map((n) {
          final m = n as Map;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassCard(
              padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
              child: Row(children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${m['title']}',
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text('${m['body']}',
                          maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11.5,
                              color: Colors.black.withOpacity(.45))),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 19,
                      color: Color(0xFFC0392B)),
                  onPressed: () => _run(
                      () => ApiClient.delete('/api/notices/${m['id']}',
                          headers: _h),
                      '已删除'),
                ),
              ]),
            ),
          );
        }),
    ]);
  }

  Future<void> _addNotice() async {
    final t = TextEditingController();
    final b = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('发布公告'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: t,
              decoration: const InputDecoration(hintText: '标题')),
          const SizedBox(height: 12),
          TextField(controller: b, maxLines: 4,
              decoration: const InputDecoration(hintText: '内容')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false),
              child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(d, true),
              child: const Text('发布')),
        ],
      ),
    );
    if (ok != true) return;
    if (t.text.trim().isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('标题不能为空')));
      return;
    }
    await _run(
        () => ApiClient.post('/api/notices',
            {'title': t.text.trim(), 'body': b.text.trim()}, headers: _h),
        '已发布');
  }

  // ── 版本 ──
  Widget _releasesTab() {
    if (_releases.isEmpty) {
      return const EmptyState(title: '没有版本提案',
          hint: 'AI Agent 提交的更新会出现在这里',
          icon: Icons.rocket_launch_outlined);
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _releases.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (c, i) {
        final r = _releases[i] as Map;
        final pending = '${r['status']}' == 'pending';
        return GlassCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('${r['version']}',
                  style: const TextStyle(fontSize: 15,
                      fontWeight: FontWeight.w600)),
              const SizedBox(width: 8),
              Text(pending ? '待审' : '${r['status']}', style: AppText.meta),
            ]),
            const SizedBox(height: 8),
            Text('${r['note'] ?? ''}',
                maxLines: 3, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, height: 1.6,
                    color: Colors.black.withOpacity(.5))),
            if (pending) ...[
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _run(
                        () => ApiClient.post('/api/releases/${r['id']}/reject',
                            {}, headers: _h),
                        '已拒绝'),
                    child: const Text('拒绝'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => _run(
                        () => ApiClient.post('/api/releases/${r['id']}/approve',
                            {}, headers: _h),
                        '已通过'),
                    child: const Text('通过'),
                  ),
                ),
              ]),
            ],
          ]),
        );
      },
    );
  }

  // ── 用户 ──
  Widget _usersTab() {
    if (_users.isEmpty) {
      return const EmptyState(title: '没有用户', icon: Icons.people_outline);
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _users.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (c, i) {
        final u = _users[i] as Map;
        return GlassCard(
          padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
          child: Row(children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: const Color(0xFFDCEBEC),
              child: Text('${u['name']}'.characters.first,
                  style: const TextStyle(fontSize: 13,
                      color: Color(0xFF2E4E50))),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${u['name']}', style: const TextStyle(fontSize: 14)),
                  Text('${u['xp'] ?? 0} 经验 · 编号 ${u['no'] ?? '-'}',
                      style: AppText.meta),
                ],
              ),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_horiz, size: 18),
              onSelected: (v) async {
                if (v == 'xp') {
                  final c = TextEditingController(text: '100');
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (d) => AlertDialog(
                      title: Text('给 ${u['name']} 加经验'),
                      content: TextField(controller: c,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(hintText: '数量')),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(d, false),
                            child: const Text('取消')),
                        FilledButton(onPressed: () => Navigator.pop(d, true),
                            child: const Text('加')),
                      ],
                    ),
                  );
                  if (ok != true) return;
                  final n = int.tryParse(c.text.trim()) ?? 0;
                  if (n == 0) return;
                  await _run(
                      () => ApiClient.post('/api/users/xp',
                          {'name': u['name'], 'delta': n}, headers: _h),
                      '已加 $n 经验');
                } else if (v == 'title') {
                  final c = TextEditingController(text: 'scholar');
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (d) => AlertDialog(
                      title: Text('设置 ${u['name']} 的称号'),
                      content: TextField(controller: c,
                          decoration: const InputDecoration(
                              hintText: 'founder/admin/scholar/artist/legend/newbie')),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(d, false),
                            child: const Text('取消')),
                        FilledButton(onPressed: () => Navigator.pop(d, true),
                            child: const Text('设置')),
                      ],
                    ),
                  );
                  if (ok != true) return;
                  await _run(
                      () => ApiClient.post('/api/profile', {
                            'name': u['name'],
                            'avatar': '',
                            'bio': '',
                            'title': c.text.trim(),
                          }, headers: _h),
                      '称号已设置');
                } else if (v == 'scope') {
                  final c = TextEditingController(text: 'all');
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (d) => AlertDialog(
                      title: Text('设置 ${u['name']} 的管理权限'),
                      content: Column(mainAxisSize: MainAxisSize.min, children: [
                        const Text('all=全部 / content=只管内容 / user=只管用户',
                            style: TextStyle(fontSize: 12)),
                        const SizedBox(height: 10),
                        TextField(controller: c,
                            decoration: const InputDecoration(
                                hintText: 'all / content / user')),
                      ]),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(d, false),
                            child: const Text('取消')),
                        FilledButton(onPressed: () => Navigator.pop(d, true),
                            child: const Text('设置')),
                      ],
                    ),
                  );
                  if (ok != true) return;
                  await _run(
                      () => ApiClient.post('/api/admin/bind', {
                            'name': u['name'],
                            'scope': c.text.trim().isEmpty
                                ? 'all' : c.text.trim(),
                          }, headers: _h),
                      '权限已设置');
                } else if (v == 'unbind') {
                  final ok = await _confirm('解绑 ${u['name']} 的手机号？');
                  if (!ok) return;
                  await _run(
                      () => ApiClient.post('/api/admin/unbind',
                          {'name': u['name']}, headers: _h),
                      '已解绑');
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'xp', child: Text('加经验')),
                PopupMenuItem(value: 'title', child: Text('设称号')),
                PopupMenuItem(value: 'scope', child: Text('设管理权限')),
                PopupMenuItem(value: 'unbind', child: Text('解绑手机')),
              ],
            ),
          ]),
        );
      },
    );
  }

  // ── 审核（媒体 + 工坊）──
  Widget _reviewTab() {
    final mp = _media
        .where((m) => m is Map && '${m['status']}' == 'pending').toList();
    final wp = _workshop
        .where((w) => w is Map && '${w['status']}' == 'pending').toList();
    if (mp.isEmpty && wp.isEmpty && _lib.isEmpty && _mk.isEmpty) {
      return const EmptyState(title: '没有待审内容',
          icon: Icons.fact_check_outlined);
    }
    return ListView(padding: const EdgeInsets.all(16), children: [
      if (mp.isNotEmpty) ...[
        Text('媒体（${mp.length}）', style: adminSectionStyle),
        const SizedBox(height: 10),
        ...mp.map((m) {
          final x = m as Map;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassCard(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
              child: Row(children: [
                Expanded(child: Text('${x['kind']} · ${x['author']}',
                    style: const TextStyle(fontSize: 13.5))),
                TextButton(
                  onPressed: () => _run(
                      () => ApiClient.post('/api/media/${x['id']}/review',
                          {'ok': false}, headers: _h),
                      '已拒绝'),
                  child: const Text('拒绝'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 14)),
                  onPressed: () => _run(
                      () => ApiClient.post('/api/media/${x['id']}/review',
                          {'ok': true}, headers: _h),
                      '已通过'),
                  child: const Text('通过'),
                ),
              ]),
            ),
          );
        }),
      ],
      if (_lib.isNotEmpty) ...[
        const SizedBox(height: 10),
        Text('藏书阁（${_lib.length}）', style: AppText.section),
        const SizedBox(height: 10),
        ..._lib.map((x0) {
          final x = x0 as Map;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassCard(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
              child: Row(children: [
                Expanded(child: Text('${x['title']} · ${x['author']}',
                    maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13.5))),
                TextButton(
                  onPressed: () => _run(
                      () => ApiClient.post('/api/library/${x['id']}/review',
                          {'ok': false}, headers: _h), '已拒绝'),
                  child: const Text('拒绝'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 14)),
                  onPressed: () => _run(
                      () => ApiClient.post('/api/library/${x['id']}/review',
                          {'ok': true}, headers: _h), '已通过'),
                  child: const Text('通过'),
                ),
              ]),
            ),
          );
        }),
      ],
      if (_mk.isNotEmpty) ...[
        const SizedBox(height: 10),
        Text('市场（${_mk.length}）', style: AppText.section),
        const SizedBox(height: 10),
        ..._mk.map((x0) {
          final x = x0 as Map;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassCard(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
              child: Row(children: [
                Expanded(child: Text('${x['title']} · ${x['price']}积分',
                    maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13.5))),
                TextButton(
                  onPressed: () => _run(
                      () => ApiClient.post('/api/market/${x['id']}/review',
                          {'ok': false}, headers: _h), '已拒绝'),
                  child: const Text('拒绝'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 14)),
                  onPressed: () => _run(
                      () => ApiClient.post('/api/market/${x['id']}/review',
                          {'ok': true}, headers: _h), '已上架'),
                  child: const Text('上架'),
                ),
              ]),
            ),
          );
        }),
      ],
      if (wp.isNotEmpty) ...[
        const SizedBox(height: 10),
        Text('作品（${wp.length}）', style: adminSectionStyle),
        const SizedBox(height: 10),
        ...wp.map((w) {
          final x = w as Map;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassCard(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
              child: Row(children: [
                Expanded(child: Text('${x['name']} · ${x['author']}',
                    style: const TextStyle(fontSize: 13.5))),
                TextButton(
                  onPressed: () => _run(
                      () => ApiClient.post('/api/workshop/${x['id']}/review',
                          {'ok': false}, headers: _h),
                      '已拒绝'),
                  child: const Text('拒绝'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 14)),
                  onPressed: () => _run(
                      () => ApiClient.post('/api/workshop/${x['id']}/review',
                          {'ok': true}, headers: _h),
                      '已通过'),
                  child: const Text('通过'),
                ),
              ]),
            ),
          );
        }),
      ],
    ]);
  }

  Future<bool> _confirm(String msg) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        content: Text(msg),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false),
              child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(d, true),
              child: const Text('确定')),
        ],
      ),
    );
    return r == true;
  }
}
