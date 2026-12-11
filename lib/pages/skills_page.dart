/// 技能插件：启用就能用的 AI 角色
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';
import '../widgets/post_card.dart';
import 'skill_fuse_page.dart';

class SkillsPage extends StatefulWidget {
  const SkillsPage({super.key});
  @override
  State<SkillsPage> createState() => _SkillsPageState();
}

class _SkillsPageState extends State<SkillsPage> {
  List _skills = const [];
  List _fusions = const [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final j = await ApiClient.get('/api/skills');
      if (j is Map) {
        setState(() {
          _skills = (j['skills'] is List) ? j['skills'] : const [];
          _fusions = (j['fusions'] is List) ? j['fusions'] : const [];
          _loading = false;
        });
      } else {
        setState(() => _loading = false);
      }
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _create() async {
    final n = TextEditingController();
    final d = TextEditingController();
    final p = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('新建技能'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: n,
                decoration: const InputDecoration(hintText: '名字（如：毒舌点评）')),
            const SizedBox(height: 10),
            TextField(controller: d,
                decoration: const InputDecoration(hintText: '一句话说明')),
            const SizedBox(height: 10),
            TextField(controller: p, maxLines: 6,
                decoration: const InputDecoration(
                    hintText: '提示词：告诉它该怎么做（至少 10 字）')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false),
              child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true),
              child: const Text('创建')),
        ],
      ),
    );
    if (ok != true || n.text.trim().isEmpty) return;
    try {
      await ApiClient.post('/api/skills', {
        'name': n.text.trim(),
        'icon': '✨',
        'desc': d.text.trim(),
        'prompt': p.text.trim(),
        'tools': 'now_time',
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('技能已创建')));
      _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('失败：${e.message}')));
    } catch (_) {}
  }

  void _use(Map s) {
    final me = SessionScope.of(context).name ?? '';
    Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => SkillRunPage(
            name: '${s['name']}',
            prompt: '${s['prompt']}',
            tools: '${s['tools'] ?? ''}',
            owner: me)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('技能'),
        actions: [
          TextButton.icon(
            onPressed: () async {
              await Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const SkillFusePage()));
              _load();
            },
            icon: const Icon(Icons.join_inner, size: 17),
            label: const Text('融合', style: TextStyle(fontSize: 13)),
          ),
          IconButton(onPressed: _load,
              icon: const Icon(Icons.refresh, size: 20)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _create,
        icon: const Icon(Icons.add, size: 18),
        label: const Text('新建技能'),
      ),
      body: _loading
          ? const SkeletonList(count: 3)
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
              children: [
                Text('官方技能', style: AppText.section),
                const SizedBox(height: 10),
                if (_skills.isEmpty)
                  const EmptyState(title: '还没有技能',
                      icon: Icons.auto_awesome_outlined)
                else
                  ..._skills.map((e) {
                    final m = e as Map;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GlassCard(
                        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                        onTap: () => _use(m),
                        child: Row(children: [
                          Container(
                            width: 42, height: 42,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: const Color(0xFFDCEBEC),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text('${m['icon'] ?? '✨'}',
                                style: const TextStyle(fontSize: 19)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${m['name']}',
                                    style: const TextStyle(fontSize: 15,
                                        fontWeight: FontWeight.w600)),
                                const SizedBox(height: 4),
                                Text('${m['desc'] ?? ''}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 11.5,
                                        color: Colors.black.withOpacity(.45))),
                              ],
                            ),
                          ),
                          const Icon(Icons.play_arrow, size: 18),
                        ]),
                      ),
                    );
                  }),
                if (_fusions.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Text('融合技能', style: AppText.section),
                  const SizedBox(height: 10),
                  ..._fusions.map((e) {
                    final m = e as Map;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GlassCard(
                        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                        onTap: () => _use(m),
                        child: Row(children: [
                          const Icon(Icons.join_inner, size: 20,
                              color: Color(0xFF8B5E9E)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text('${m['name']}',
                                style: const TextStyle(fontSize: 14.5,
                                    fontWeight: FontWeight.w600))),
                          const Icon(Icons.play_arrow, size: 18),
                        ]),
                      ),
                    );
                  }),
                ],
              ],
            ),
    );
  }
}

/// 运行技能
class SkillRunPage extends StatefulWidget {
  final String name;
  final String prompt;
  final String tools;
  final String owner;
  const SkillRunPage({super.key, required this.name, required this.prompt,
      required this.tools, required this.owner});

  @override
  State<SkillRunPage> createState() => _SkillRunPageState();
}

class _SkillRunPageState extends State<SkillRunPage> {
  final _in = TextEditingController();
  String? _out;
  bool _busy = false;

  Future<void> _run() async {
    final t = _in.text.trim();
    if (t.isEmpty) return;
    setState(() { _busy = true; _out = null; });
    try {
      final r = await ApiClient.post('/api/agent/run', {
        'owner': widget.owner,
        'prompt': '${widget.prompt}\n\n用户输入：$t',
      });
      final text = (r is Map)
          ? '${r['answer'] ?? r['text'] ?? r['content'] ?? r}'
          : '$r';
      setState(() { _out = text; _busy = false; });
    } on ApiException catch (e) {
      setState(() { _out = '失败：${e.message}'; _busy = false; });
    } catch (e) {
      setState(() { _out = '失败：$e'; _busy = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(widget.name)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 30),
        children: [
          GlassCard(
            child: TextField(
              controller: _in,
              maxLines: 4,
              decoration: const InputDecoration(
                  hintText: '想让它做什么？说清楚一点'),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(height: 46,
            child: FilledButton(
              onPressed: _busy ? null : _run,
              child: _busy
                  ? const SizedBox(width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2,
                          color: Colors.white))
                  : const Text('运行'),
            )),
          if (_out != null) ...[
            const SizedBox(height: 16),
            GlassCard(child: SelectableText(_out!,
                style: const TextStyle(fontSize: 14, height: 1.9))),
          ],
        ],
      ),
    );
  }
}
