/// 接力画大厅：谁都能接，每人有次数限制
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';
import '../widgets/post_card.dart';
import 'draw_page.dart';

class RelayHallPage extends StatefulWidget {
  const RelayHallPage({super.key});
  @override
  State<RelayHallPage> createState() => _RelayHallPageState();
}

class _RelayHallPageState extends State<RelayHallPage> {
  List _items = const [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final j = await ApiClient.get('/api/relay');
      setState(() {
        _items = (j is List) ? j : const [];
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _join(Map m) async {
    final players = (m['players'] is List)
        ? (m['players'] as List).map((e) => '$e').toList()
        : <String>[];
    final me = SessionScope.of(context).name ?? '';
    final limit = (m['per_limit'] is num) ? (m['per_limit'] as num).toInt() : 1;
    if ('${m['status']}' == 'done') {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('这板已经画完了')));
      return;
    }
    if (players.isNotEmpty && !players.contains(me)) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('你不在这个接力板名单里')));
      return;
    }
    final prog = (m['progress'] is Map) ? m['progress'] as Map : {};
    final mine = prog[me];
    final used = (mine is Map && mine['used'] is num)
        ? (mine['used'] as num).toInt() : 0;
    if (used >= limit) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('你已经画满 $limit 笔了，等别人补')));
      return;
    }
    final base = (m['layers'] is List)
        ? (m['layers'] as List).map((e) => '$e').toList()
        : <String>[];
    final ok = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => DrawPage(
            relayId: '${m['id']}', baseLayers: base)));
    if (ok == true) _load();
  }

  /// 任何人都能提交接力主题，等管理员审核
  Future<void> _submit() async {
    final t = TextEditingController();
    final d = TextEditingController();
    final ppl = TextEditingController();
    final lim = TextEditingController(text: '3');
    final rew = TextEditingController(text: '0');
    final me = SessionScope.of(context).name ?? '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('发起接力画'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: t,
                decoration: const InputDecoration(hintText: '画什么？（主题）')),
            const SizedBox(height: 10),
            TextField(controller: d, maxLines: 3,
                decoration: const InputDecoration(hintText: '补充说明（可不填）')),
            const SizedBox(height: 10),
            TextField(controller: ppl,
                decoration: const InputDecoration(
                    hintText: '参与者，逗号分隔（留空=所有人）')),
            const SizedBox(height: 10),
            TextField(controller: lim, keyboardType: TextInputType.number,
                decoration: const InputDecoration(hintText: '每人几笔')),
            const SizedBox(height: 10),
            TextField(controller: rew, keyboardType: TextInputType.number,
                decoration: const InputDecoration(hintText: '完成奖励积分（可 0）')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false),
              child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true),
              child: const Text('提交审核')),
        ],
      ),
    );
    if (ok != true || t.text.trim().isEmpty) return;
    try {
      await ApiClient.post('/api/relay/submit', {
        'title': t.text.trim(),
        'desc': d.text.trim(),
        'owner': me,
        'players': ppl.text.trim(),
        'per_limit': int.tryParse(lim.text.trim()) ?? 3,
        'reward': int.tryParse(rew.text.trim()) ?? 0,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已提交，等管理员审核通过后出现在大厅')));
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('提交没成功，稍后再试')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('接力画'), actions: [
        IconButton(onPressed: _load,
            icon: const Icon(Icons.refresh, size: 20)),
      ]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _submit,
        icon: const Icon(Icons.edit_outlined, size: 18),
        label: const Text('发起接力'),
      ),
      body: _loading
          ? const SkeletonList(count: 3)
          : _items.isEmpty
              ? const EmptyState(
                  title: '还没有接力板',
                  hint: '管理员可以在管理端发起一块',
                  icon: Icons.draw_outlined)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
                    itemCount: _items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (c, i) => _card(_items[i] as Map),
                  ),
                ),
    );
  }

  Widget _card(Map m) {
    final players = (m['players'] is List) ? m['players'] as List : const [];
    final limit = (m['per_limit'] is num) ? (m['per_limit'] as num).toInt() : 1;
    final done = '${m['status']}' == 'done';
    final me = SessionScope.of(context).name ?? '';
    final prog = (m['progress'] is Map) ? m['progress'] as Map : {};
    final mine = prog[me];
    final used = (mine is Map && mine['used'] is num)
        ? (mine['used'] as num).toInt() : 0;

    return GlassCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text('${m['title']}',
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15,
                      fontWeight: FontWeight.w600)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFDCEBEC),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text('每人 $limit 笔',
                  style: const TextStyle(fontSize: 10.5,
                      color: Color(0xFF2E4E50))),
            ),
          ]),
          const SizedBox(height: 8),
          if (done && '${m['signatures'] ?? ''}'.isNotEmpty) ...[
            Text('署名：${(('${m['signatures']}').split(',')).join(' · ')}',
                style: const TextStyle(fontSize: 11.5,
                    color: Color(0x99000000))),
            const SizedBox(height: 4),
          ],
          Text(done
                  ? '已完成'
                  : (players.contains(me)
                      ? '我的进度：$used/$limit 笔'
                      : '你不在名单里'),
              style: TextStyle(fontSize: 12,
                  color: done ? const Color(0xFF2E7D4F)
                              : Colors.black.withOpacity(.5))),
          const SizedBox(height: 6),
          Text('参与者 ${players.length} 人 · 每人 $limit 笔',
              style: AppText.meta),
          const SizedBox(height: 12),
          Row(children: [
            if ((m['reward'] ?? 0) is num && (m['reward'] as num) > 0)
              Text('完成奖励 ${m['reward']} 积分', style: AppText.meta),
            const Spacer(),
            SizedBox(
              height: 32,
              child: FilledButton(
                style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 32),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    textStyle: const TextStyle(fontSize: 12.5)),
                onPressed: done ? null : () => _join(m),
                child: Text(done
                    ? '已结束'
                    : (used >= limit ? '已画满' : '画一笔')),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}
