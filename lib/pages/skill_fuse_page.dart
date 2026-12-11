/// 技能融合：选两个技能，合成一个新技能
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';
import '../widgets/post_card.dart';

class SkillFusePage extends StatefulWidget {
  const SkillFusePage({super.key});
  @override
  State<SkillFusePage> createState() => _SkillFusePageState();
}

class _SkillFusePageState extends State<SkillFusePage> {
  List _skills = const [];
  String? _a;
  String? _b;
  bool _loading = true;
  bool _busy = false;
  String? _msg;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final j = await ApiClient.get('/api/skills');
      setState(() {
        _skills = (j is Map && j['skills'] is List) ? j['skills'] : const [];
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _fuse() async {
    if (_a == null || _b == null || _a == _b) {
      setState(() => _msg = '请选两个不同的技能');
      return;
    }
    setState(() { _busy = true; _msg = null; });
    try {
      final r = await ApiClient.post('/api/skills/fuse', {'a': _a, 'b': _b});
      if (!mounted) return;
      setState(() {
        _busy = false;
        _msg = '已生成融合技能：${(r is Map) ? r['name'] : ''}';
        _a = null;
        _b = null;
      });
    } on ApiException catch (e) {
      setState(() { _busy = false; _msg = '失败：${e.message}'; });
    } catch (e) {
      setState(() { _busy = false; _msg = '失败：$e'; });
    }
  }

  String _name(String? id) {
    for (final e in _skills) {
      if ('${(e as Map)['id']}' == id) return '${e['name']}';
    }
    return '未选';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('技能融合')),
      body: _loading
          ? const SkeletonList(count: 3)
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 30),
              children: [
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('选两个技能，合成一个新的',
                          style: TextStyle(fontSize: 13.5,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Text('融合后会把两种能力写进同一个角色，回答时一次给完。',
                          style: TextStyle(fontSize: 11.5, height: 1.6,
                              color: Colors.black.withOpacity(.45))),
                      const SizedBox(height: 14),
                      Row(children: [
                        Expanded(child: _picker('A', _a, (v) => setState(() => _a = v))),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8),
                          child: Icon(Icons.join_inner, size: 18,
                              color: Color(0xFF8B5E9E)),
                        ),
                        Expanded(child: _picker('B', _b, (v) => setState(() => _b = v))),
                      ]),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(height: 46,
                  child: FilledButton.icon(
                    onPressed: _busy ? null : _fuse,
                    icon: const Icon(Icons.auto_awesome, size: 18),
                    label: Text(_busy ? '融合中…' : '融合'),
                  )),
                if (_msg != null) ...[
                  const SizedBox(height: 12),
                  Center(child: Text(_msg!, style: TextStyle(fontSize: 12.5,
                      color: _msg!.startsWith('失败')
                          ? AppColor.danger : AppColor.inkSoft))),
                ],
                const SizedBox(height: 20),
                Text('可融合的技能', style: AppText.section),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: _skills.map((e) {
                  final m = e as Map;
                  return Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(.8),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.black.withOpacity(.06)),
                    ),
                    child: Text('${m['icon'] ?? ''} ${m['name']}',
                        style: const TextStyle(fontSize: 12)),
                  );
                }).toList()),
              ],
            ),
    );
  }

  Widget _picker(String label, String? value, ValueChanged<String?> onPick) {
    return GestureDetector(
      onTap: () async {
        final id = await showModalBottomSheet<String>(
          context: context,
          builder: (ctx) => ListView(
            padding: const EdgeInsets.symmetric(vertical: 10),
            children: _skills.map((e) {
              final m = e as Map;
              return ListTile(
                leading: Text('${m['icon'] ?? '✨'}',
                    style: const TextStyle(fontSize: 17)),
                title: Text('${m['name']}'),
                subtitle: Text('${m['desc'] ?? ''}', maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11)),
                onTap: () => Navigator.pop(ctx, '${m['id']}'),
              );
            }).toList(),
          ),
        );
        if (id != null) onPick(id);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(.8),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.black.withOpacity(.07)),
        ),
        child: Column(children: [
          Text(label, style: AppText.meta),
          const SizedBox(height: 4),
          Text(_name(value),
              maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13)),
        ]),
      ),
    );
  }
}
