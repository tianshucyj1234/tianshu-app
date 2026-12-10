/// 任务大厅：日常 / 周常任务，领积分与经验
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';
import '../widgets/post_card.dart';

class TasksPage extends StatefulWidget {
  const TasksPage({super.key});
  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  List _tasks = const [];
  int _points = 0;
  bool _loading = true;
  String _tab = 'daily';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final me = SessionScope.of(context).name ?? '';
    setState(() => _loading = true);
    try {
      final t = await ApiClient.get(
          '/api/tasks?name=${Uri.encodeComponent(me)}');
      final p = await ApiClient.get(
          '/api/points?name=${Uri.encodeComponent(me)}');
      setState(() {
        _tasks = (t is List) ? t : const [];
        _points = (p is Map && p['points'] is num)
            ? (p['points'] as num).toInt() : 0;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _claim(Map t) async {
    final me = SessionScope.of(context).name ?? '';
    try {
      final r = await ApiClient.post('/api/tasks/claim',
          {'name': me, 'scope': '${t['id']}'});
      if (!mounted) return;
      if (r is Map && r['already'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('这个周期已经领过了')));
      } else if (r is Map) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('领取成功：积分 +${r['points']}，经验 +${r['xp']}')));
      }
      _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('领取失败：${e.message}')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('领取失败：$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final shown = _tasks
        .where((t) => '${(t as Map)['kind']}' == _tab)
        .toList();
    final done = shown
        .where((t) => ((t as Map)['progress'] ?? 0) >=
            ((t['goal'] ?? 1) as num))
        .length;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('任务大厅'),
        actions: [
          IconButton(onPressed: _load,
              icon: const Icon(Icons.refresh, size: 20)),
        ],
      ),
      body: _loading
          ? const SkeletonList(count: 3)
          : Column(children: [
              // 积分 + 进度
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: GlassCard(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                  child: Row(children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('$_points', style: const TextStyle(
                            fontSize: 24, fontWeight: FontWeight.w700,
                            color: Color(0xFF2E4E50))),
                        Text('当前积分', style: AppText.meta),
                      ],
                    ),
                    const Spacer(),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('$done / ${shown.length}',
                            style: const TextStyle(fontSize: 15,
                                fontWeight: FontWeight.w600)),
                        Text('本周期已完成', style: AppText.meta),
                      ],
                    ),
                  ]),
                ),
              ),
              // 日常 / 周常
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                child: Row(children: [
                  _tabBtn('daily', '日常任务'),
                  const SizedBox(width: 10),
                  _tabBtn('weekly', '周常任务'),
                ]),
              ),
              Expanded(
                child: shown.isEmpty
                    ? const EmptyState(
                        title: '暂时没有任务', icon: Icons.task_alt)
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
                          itemCount: shown.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (c, i) =>
                              _taskCard(shown[i] as Map),
                        ),
                      ),
              ),
            ]),
    );
  }

  Widget _tabBtn(String key, String label) {
    final on = _tab == key;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = key),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? const Color(0xFF3E6669) : Colors.white.withOpacity(.7),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: on
                ? const Color(0xFF3E6669)
                : Colors.black.withOpacity(.06)),
          ),
          child: Text(label, style: TextStyle(fontSize: 13,
              fontWeight: on ? FontWeight.w600 : FontWeight.w400,
              color: on ? Colors.white : AppColor.inkSoft)),
        ),
      ),
    );
  }

  Widget _taskCard(Map t) {
    final goal = (t['goal'] is num) ? (t['goal'] as num).toInt() : 1;
    final prog = (t['progress'] is num) ? (t['progress'] as num).toInt() : 0;
    final claimed = t['claimed'] == true;
    final finished = prog >= goal;
    final pct = goal == 0 ? 0.0 : (prog / goal).clamp(0.0, 1.0);

    return GlassCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Text('${t['title']}',
                        style: const TextStyle(fontSize: 14.5,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCEBEC),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text('+${t['reward']} 积分',
                          style: const TextStyle(fontSize: 9.5,
                              color: Color(0xFF2E4E50))),
                    ),
                  ]),
                  const SizedBox(height: 5),
                  Text('${t['desc']}',
                      style: TextStyle(fontSize: 11.5,
                          color: Colors.black.withOpacity(.45))),
                ],
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              height: 34,
              child: claimed
                  ? const Center(child: Text('已领取',
                      style: TextStyle(fontSize: 12,
                          color: Color(0x66000000))))
                  : FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 34),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        textStyle: const TextStyle(fontSize: 12.5),
                      ),
                      onPressed: finished ? () => _claim(t) : null,
                      child: Text(finished ? '领取' : '$prog/$goal'),
                    ),
            ),
          ]),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 5,
              backgroundColor: Colors.black.withOpacity(.05),
            ),
          ),
        ],
      ),
    );
  }
}
