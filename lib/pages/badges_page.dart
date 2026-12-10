/// 勋章与称号详情
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/badges.dart';
import '../widgets/glass.dart';
import '../widgets/post_card.dart';

class BadgesPage extends StatefulWidget {
  const BadgesPage({super.key});
  @override
  State<BadgesPage> createState() => _BadgesPageState();
}

class _BadgesPageState extends State<BadgesPage> {
  String _title = 'newbie';
  List<String> _owned = const [];
  int _xp = 0;
  bool _loading = true;

  static const _allMedals = <String, String>{
    'first': '初次发帖',
    'ten': '十篇帖',
    'hundred': '百篇帖',
    'gold': '人气作者',
    'explore': '四处探索',
    'media': '媒体达人',
    'social': '社交达人',
    'chat': '健谈者',
  };

  static const _allTitles = <String, String>{
    'founder': '创始者 · 论坛的建立者',
    'admin': '管理员 · 参与站务',
    'scholar': '学者 · 长期输出知识',
    'artist': '创作者 · 发布过作品',
    'legend': '传说 · 难以企及的影响力',
    'newbie': '新来者 · 刚刚开始',
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final me = SessionScope.of(context).name ?? '';
    try {
      final pf = await ApiClient.get('/api/profile?name=${Uri.encodeComponent(me)}');
      final u = await ApiClient.get('/api/me');
      if (pf is Map) {
        setState(() {
          _title = '${pf['title'] ?? 'newbie'}';
          final b = pf['badges'];
          if (b is List) _owned = b.map((e) => '$e').toList();
          if (u is Map && u['xp'] is num) _xp = (u['xp'] as num).toInt();
          _loading = false;
        });
        return;
      }
    } catch (_) {}
    setState(() => _loading = false);
  }

  Future<void> _equip(String t) async {
    final me = SessionScope.of(context).name ?? '';
    try {
      await ApiClient.post('/api/profile', {'name': me, 'title': t});
      if (!mounted) return;
      setState(() => _title = t);
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('称号已佩戴')));
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('佩戴失败：${e.message}')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('佩戴失败：$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('勋章与称号')),
      body: _loading
          ? const SkeletonList(count: 2)
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
              children: [
                GlassCard(
                  child: Row(children: [
                    TitleChip(title: _title, large: true),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_allTitles[_title] ?? _title,
                              style: const TextStyle(fontSize: 13,
                                  fontWeight: FontWeight.w600)),
                          const SizedBox(height: 5),
                          Text('当前经验 $_xp', style: AppText.meta),
                        ],
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 20),
                _section('我的勋章（${_owned.length}/${_allMedals.length}）'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 16, runSpacing: 16,
                  children: _allMedals.entries.map((e) {
                    final on = _owned.contains(e.key);
                    return Opacity(
                      opacity: on ? 1 : 0.25,
                      child: Column(children: [
                        MedalBadge(id: e.key, label: e.value, size: 52),
                        const SizedBox(height: 6),
                        SizedBox(
                          width: 62,
                          child: Text(e.value, textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 10.5)),
                        ),
                      ]),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),
                _section('称号一览'),
                const SizedBox(height: 12),
                ..._allTitles.entries.map((e) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(children: [
                        TitleChip(title: e.key),
                        const SizedBox(width: 12),
                        Expanded(child: Text(e.value, style: TextStyle(
                            fontSize: 12, height: 1.6,
                            color: Colors.black.withOpacity(0.5)))),
                        if (e.key != _title)
                          SizedBox(
                            height: 30,
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 30),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10),
                                  textStyle: const TextStyle(fontSize: 11.5)),
                              onPressed: () => _equip(e.key),
                              child: const Text('佩戴'),
                            ),
                          )
                        else
                          const Text('已佩戴', style: TextStyle(
                              fontSize: 11, color: Color(0xFF2E7D4F))),
                      ]),
                    )),
                const SizedBox(height: 20),
                Center(
                  child: Text('勋章随行为自动获得，暂不支持手动购买',
                      style: TextStyle(fontSize: 11,
                          color: Colors.black.withOpacity(0.3))),
                ),
              ],
            ),
    );
  }

  Widget _section(String t) => Text(t, style: TextStyle(fontSize: 12,
      letterSpacing: 1, fontWeight: FontWeight.w600,
      color: Colors.black.withOpacity(0.42)));
}
