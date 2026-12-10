/// 悬赏大厅：发悬赏（冻结积分）、接单、采纳打款
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';
import '../widgets/post_card.dart';

class BountiesPage extends StatefulWidget {
  const BountiesPage({super.key});
  @override
  State<BountiesPage> createState() => _BountiesPageState();
}

class _BountiesPageState extends State<BountiesPage> {
  List _open = const [];
  List _mine = const [];
  bool _loading = true;
  int _points = 0;
  String _tab = 'open';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final me = SessionScope.of(context).name ?? '';
    setState(() => _loading = true);
    try {
      final o = await ApiClient.get('/api/bounties');
      final p = await ApiClient.get(
          '/api/points?name=${Uri.encodeComponent(me)}');
      final all = (o is List) ? o : const [];
      setState(() {
        _open = all.where((e) => '${(e as Map)['status']}' == 'open').toList();
        _mine = all.where((e) => '${(e as Map)['owner']}' == me).toList();
        _points = (p is Map && p['points'] is num)
            ? (p['points'] as num).toInt() : 0;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _create() async {
    final t = TextEditingController();
    final d = TextEditingController();
    final r = TextEditingController(text: '20');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('发布悬赏'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: t,
                decoration: const InputDecoration(hintText: '要解决什么问题')),
            const SizedBox(height: 10),
            TextField(controller: d, maxLines: 3,
                decoration: const InputDecoration(hintText: '补充说明')),
            const SizedBox(height: 10),
            TextField(controller: r, keyboardType: TextInputType.number,
                decoration: const InputDecoration(hintText: '悬赏积分')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false),
              child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true),
              child: const Text('发布（冻结积分）')),
        ],
      ),
    );
    if (ok != true || t.text.trim().isEmpty) return;
    try {
      await ApiClient.post('/api/bounties', {
        'title': t.text.trim(),
        'desc': d.text.trim(),
        'reward': int.tryParse(r.text.trim()) ?? 20,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('悬赏已发布，积分已冻结')));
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

  Future<void> _take(Map b) async {
    final me = SessionScope.of(context).name ?? '';
    final a = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('接单'),
        content: TextField(controller: a, maxLines: 5,
            decoration: const InputDecoration(hintText: '写下你的解决思路 / 答案')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false),
              child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true),
              child: const Text('提交')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ApiClient.post('/api/bounties/${b['id']}/take',
          {'name': me, 'answer': a.text.trim()});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已提交，等发布者采纳')));
      _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('失败：${e.message}')));
    } catch (_) {}
  }

  Future<void> _pay(Map b) async {
    final me = SessionScope.of(context).name ?? '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('采纳 ${b['taker']}？'),
        content: Text('将把 ${b['reward']} 积分转给 Ta。\n\n答案：\n${b['answer'] ?? ''}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false),
              child: const Text('再看看')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true),
              child: const Text('采纳并打款')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ApiClient.post('/api/bounties/${b['id']}/pay', {'name': me});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已采纳，积分已转出')));
      _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('失败：${e.message}')));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final me = SessionScope.of(context).name ?? '';
    final shown = _tab == 'open' ? _open : _mine;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('悬赏'),
        actions: [
          IconButton(onPressed: _load,
              icon: const Icon(Icons.refresh, size: 20)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _create,
        icon: const Icon(Icons.campaign_outlined, size: 18),
        label: const Text('发悬赏'),
      ),
      body: _loading
          ? const SkeletonList(count: 3)
          : Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text('接单后 7 天未采纳，积分自动判给接单者',
                    style: TextStyle(fontSize: 11,
                        color: Colors.black.withOpacity(.4))),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                child: Row(children: [
                  GlassCard(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    child: Text('$_points 积分',
                        style: const TextStyle(fontSize: 14,
                            fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: _tabBtn('open', '进行中')),
                  const SizedBox(width: 8),
                  Expanded(child: _tabBtn('mine', '我发布的')),
                ]),
              ),
              Expanded(
                child: shown.isEmpty
                    ? EmptyState(
                        title: _tab == 'open' ? '还没有悬赏' : '你还没发过悬赏',
                        hint: '点右下角「发悬赏」',
                        icon: Icons.campaign_outlined)
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                          itemCount: shown.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (c, i) =>
                              _card(shown[i] as Map, me),
                        ),
                      ),
              ),
            ]),
    );
  }

  Widget _tabBtn(String k, String label) {
    final on = _tab == k;
    return GestureDetector(
      onTap: () => setState(() => _tab = k),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: on ? const Color(0xFF3E6669) : Colors.white.withOpacity(.7),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: on
              ? const Color(0xFF3E6669) : Colors.black.withOpacity(.06)),
        ),
        child: Text(label, style: TextStyle(fontSize: 12.5,
            color: on ? Colors.white : AppColor.inkSoft)),
      ),
    );
  }

  Widget _card(Map b, String me) {
    final owner = '${b['owner']}' == me;
    final answered = '${b['status']}' == 'answered';
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text('${b['title']}', maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15,
                      fontWeight: FontWeight.w600)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1DC),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text('${b['reward']} 积分',
                  style: const TextStyle(fontSize: 11,
                      color: Color(0xFF8A5A00))),
            ),
          ]),
          if ('${b['desc']}'.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('${b['desc']}', maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, height: 1.55,
                    color: Colors.black.withOpacity(.5))),
          ],
          const SizedBox(height: 12),
          Row(children: [
            Text('${b['owner']}', style: AppText.meta),
            if (answered) ...[
              const SizedBox(width: 8),
              Text('· ${b['taker']} 已作答', style: AppText.meta),
            ],
            const Spacer(),
            if (owner && answered)
              SizedBox(height: 32,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 32),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      textStyle: const TextStyle(fontSize: 12)),
                  onPressed: () => _pay(b),
                  child: const Text('采纳打款'),
                ))
            else if (!owner && !answered)
              SizedBox(height: 32,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 32),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      textStyle: const TextStyle(fontSize: 12)),
                  onPressed: () => _take(b),
                  child: const Text('接单'),
                ))
            else
              Text(answered ? '等待采纳' : '已回答',
                  style: AppText.meta),
          ]),
        ],
      ),
    );
  }
}
