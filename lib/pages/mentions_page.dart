/// 提及我的：谁在哪个帖子里 @ 了我
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';
import '../widgets/post_card.dart';

class MentionsPage extends StatefulWidget {
  const MentionsPage({super.key});
  @override
  State<MentionsPage> createState() => _MentionsPageState();
}

class _MentionsPageState extends State<MentionsPage> {
  List _items = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final me = SessionScope.of(context).name ?? '';
    setState(() => _loading = true);
    try {
      final j = await ApiClient.get(
          '/api/mentions?me=${Uri.encodeComponent(me)}');
      if (j is Map) {
        setState(() {
          _items = (j['items'] is List) ? j['items'] : const [];
          _loading = false;
        });
      } else {
        setState(() => _loading = false);
      }
      // 打开即标记已读
      await ApiClient.post('/api/mentions/read', {'name': me});
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  String _ago(int? ts) {
    if (ts == null) return '';
    final d = DateTime.now().millisecondsSinceEpoch - ts;
    if (d < 60000) return '刚刚';
    if (d < 3600000) return '${d ~/ 60000} 分钟前';
    if (d < 86400000) return '${d ~/ 3600000} 小时前';
    return '${d ~/ 86400000} 天前';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('提到我的'), actions: [
        IconButton(onPressed: _load,
            icon: const Icon(Icons.refresh, size: 20)),
      ]),
      body: _loading
          ? const SkeletonList(count: 3)
          : _items.isEmpty
              ? const EmptyState(
                  title: '还没有人提到你',
                  hint: '别人写 @你的名字 就会出现在这里',
                  icon: Icons.alternate_email)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
                    itemCount: _items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (c, i) {
                      final m = _items[i] as Map;
                      return GlassCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              const Icon(Icons.alternate_email,
                                  size: 14, color: Color(0xFFC0392B)),
                              const SizedBox(width: 6),
                              Text('${m['speaker'] ?? ''}',
                                  style: const TextStyle(fontSize: 13,
                                      fontWeight: FontWeight.w600)),
                              const Spacer(),
                              Text(_ago((m['ts'] is num)
                                      ? (m['ts'] as num).toInt() : null),
                                  style: AppText.meta),
                            ]),
                            const SizedBox(height: 8),
                            Text('${m['snippet'] ?? ''}',
                                style: TextStyle(fontSize: 13, height: 1.6,
                                    color: Colors.black.withOpacity(.6))),
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
