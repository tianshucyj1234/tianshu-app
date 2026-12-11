/// AI Agent 控制台
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/local_db.dart';
import '../core/theme.dart';
import '../widgets/post_card.dart';
import '../widgets/glass.dart';

/// Agent 控制台：下任务 → 看它一步步调工具 → 拿结果
class AgentPage extends StatefulWidget {
  const AgentPage({super.key});
  @override
  State<AgentPage> createState() => _AgentPageState();
}

class _AgentPageState extends State<AgentPage> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  bool _running = false;
  String? _answer;
  String? _error;
  List _steps = [];
  List<Map<String, Object?>> _history = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<String> _myName() async {
    try {
      final j = await ApiClient.get('/api/me');
      if (j is Map && j['name'] != null) return '${j['name']}';
    } catch (_) {}
    return 'guest';
  }

  Future<void> _loadHistory() async {
    final rows = await LocalDb.tasks();
    if (mounted) setState(() => _history = rows);
  }

  Future<void> _run() async {
    final prompt = _input.text.trim();
    if (prompt.isEmpty) return;
    setState(() {
      _running = true;
      _answer = null;
      _error = null;
      _steps = [];
    });
    final done = await LocalDb.tasks();
    if (done.isNotEmpty) setState(() => _history = done);

    try {
      final me = await _myName();
      final j = await ApiClient.post(
          '/api/agent/run', {'owner': me, 'prompt': prompt});

      if (j is Map) {
        if (j['ok'] == true) {
          setState(() {
            _answer = '${j['answer'] ?? ''}';
            _steps = (j['log'] is List) ? j['log'] as List : [];
          });
          await LocalDb.saveTask('${j['id'] ?? DateTime.now().millisecondsSinceEpoch}',
              prompt, 'done', result: _answer ?? '');
        } else {
          setState(() => _error = '${j['error'] ?? '执行失败'}');
        }
      }
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = '网络错误');
    } finally {
      if (mounted) setState(() => _running = false);
      _loadHistory();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(_scroll.position.maxScrollExtent,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('AI Agent'), actions: [
        IconButton(
          onPressed: () async {
            try {
              final j = await ApiClient.get('/api/agent/tools');
              final list = (j is List) ? j : [];
              if (!mounted) return;
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                builder: (_) => DraggableScrollableSheet(
                  expand: false,
                  initialChildSize: 0.6,
                  builder: (c, sc) => ListView(
                    controller: sc,
                    padding: const EdgeInsets.all(18),
                    children: [
                      const Text('可用工具',
                          style: TextStyle(fontSize: 16,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 12),
                      ..._grouped(list),
                    ],
                  ),
                ),
              );
            } catch (_) {}
          },
          icon: const Icon(Icons.handyman_outlined, size: 20),
        ),
      ]),
      body: Column(children: [
        Expanded(
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsets.all(16),
            children: [
              if (_running) ..._buildRunning(),
              if (_error != null) ...[
                Card(
                  color: const Color(0xFFFFF3F1),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(children: [
                      const Icon(Icons.error_outline,
                          color: Colors.redAccent, size: 18),
                      const SizedBox(width: 10),
                      Expanded(child: Text(_error!,
                          style: const TextStyle(fontSize: 13))),
                    ]),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (_steps.isNotEmpty) ...[
                const Text('执行过程',
                    style: TextStyle(fontSize: 13,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                ..._steps.asMap().entries.map((e) {
                  final s = e.value as Map;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            CircleAvatar(radius: 9,
                              backgroundColor: AppColor.ink,
                              child: Text('${e.key + 1}',
                                  style: const TextStyle(fontSize: 9,
                                      color: Colors.white))),
                            const SizedBox(width: 8),
                            Text('${s['tool']}',
                                style: const TextStyle(fontSize: 12.5,
                                    fontWeight: FontWeight.w600)),
                          ]),
                          const SizedBox(height: 6),
                          Text('${s['result']}',
                              maxLines: 4, overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12, height: 1.6,
                                  color: Colors.black.withOpacity(0.55))),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 6),
              ],
              if (_answer != null)
                GlassCard(
                  child: SelectableText(_answer!,
                        style: const TextStyle(fontSize: 14.5, height: 1.9)),
                ),
              if (_answer == null && _error == null && !_running) ...[
                const SizedBox(height: 60),
                Center(child: Column(children: [
                  Icon(Icons.auto_awesome, size: 34,
                      color: Colors.black.withOpacity(0.15)),
                  const SizedBox(height: 14),
                  Text('给 Agent 下个任务',
                      style: TextStyle(fontSize: 15,
                          color: Colors.black.withOpacity(0.5))),
                  const SizedBox(height: 8),
                  Text('它会自己调工具、查资料、给结论',
                      style: TextStyle(fontSize: 12.5,
                          color: Colors.black.withOpacity(0.32))),
                  const SizedBox(height: 26),
                  Text('快捷指令',
                      style: TextStyle(fontSize: 12,
                          color: Colors.black.withOpacity(0.4))),
                  const SizedBox(height: 12),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    '查一下论坛有多少用户',
                    '服务器磁盘还剩多少',
                    '最近 5 篇帖子讲什么',
                    '搜一下和 AI 有关的帖子',
                    '帮我设计一个插件',
                  ].map((t) => ActionChip(
                    label: Text(t, style: const TextStyle(fontSize: 12)),
                    onPressed: () {
                      _input.text = t;
                      _run();
                    },
                  )).toList()),
                ])),
              ],
              if (_history.isNotEmpty && _answer == null) ...[
                const SizedBox(height: 30),
                Text('最近任务',
                    style: TextStyle(fontSize: 12,
                        color: Colors.black.withOpacity(0.4))),
                const SizedBox(height: 8),
                ..._history.take(8).map((t) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(children: [
                    Icon(
                      t['status'] == 'done'
                          ? Icons.check_circle_outline
                          : Icons.error_outline,
                      size: 15,
                      color: t['status'] == 'done'
                          ? const Color(0xFF2E7D4F)
                          : Colors.redAccent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text('${t['title']}',
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.5,
                            color: Colors.black.withOpacity(0.55)))),
                  ]),
                )),
              ],
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.55),
              border: Border(
                  top: BorderSide(color: Colors.white.withOpacity(.7))),
            ),
            child: Row(children: [
              Expanded(child: TextField(
                controller: _input,
                maxLines: null,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _run(),
                decoration: InputDecoration(
                  hintText: '让它做什么？例如「查一下服务器磁盘占用」',
                  isDense: true,
                  fillColor: AppColor.paper,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: BorderSide.none),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: BorderSide.none),
                ),
              )),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _running ? null : _run,
                icon: _running
                    ? const SizedBox(width: 16, height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2,
                            color: Colors.white))
                    : const Icon(Icons.play_arrow_rounded, size: 20),
              ),
            ]),
          ),
        ),
      ]),
    );
  }

  static const _groupNames = {
    'ai': 'AI 能力', 'forum': '论坛查询', 'web': '联网',
    'memory': '记忆', 'action': '操作', 'system': '系统', 'util': '工具',
  };

  List<Widget> _grouped(List list) {
    final byGroup = <String, List>{};
    for (final raw in list) {
      final t = raw as Map;
      final g = '${t['group'] ?? 'util'}';
      byGroup.putIfAbsent(g, () => []).add(t);
    }
    const order = ['ai', 'forum', 'web', 'memory', 'action', 'system', 'util'];
    final out = <Widget>[];
    for (final g in order) {
      final items = byGroup[g];
      if (items == null || items.isEmpty) continue;
      out.add(Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 4),
        child: Text(_groupNames[g] ?? g,
            style: TextStyle(fontSize: 11.5, letterSpacing: .5,
                fontWeight: FontWeight.w600,
                color: Colors.black.withOpacity(0.45))),
      ));
      for (final t in items) {
        out.add(ListTile(
          dense: true,
          leading: const Icon(Icons.build_outlined, size: 17),
          title: Row(children: [
            Text('${t['name']}', style: const TextStyle(fontSize: 13.5)),
            if (t['admin_only'] == true) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 5, vertical: 1.5),
                decoration: BoxDecoration(
                  color: const Color(0xFFC0392B).withOpacity(.10),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text('管理员',
                    style: TextStyle(fontSize: 9,
                        color: Color(0xFFC0392B))),
              ),
            ],
          ]),
          subtitle: Text('${t['desc']}',
              style: const TextStyle(fontSize: 12)),
        ));
      }
    }
    return out;
  }

  List<Widget> _buildRunning() => [
    const SizedBox(height: 8),
    Row(children: [
      const SizedBox(width: 16, height: 16,
          child: CircularProgressIndicator(strokeWidth: 2)),
      const SizedBox(width: 12),
      Text('正在思考并调用工具…',
          style: TextStyle(fontSize: 13,
              color: Colors.black.withOpacity(0.5))),
    ]),
    const SizedBox(height: 18),
  ];
}
