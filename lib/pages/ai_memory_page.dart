/// AI 记忆：Agent 沉淀下来的长期记忆
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';
import '../widgets/post_card.dart';

class AiMemoryPage extends StatefulWidget {
  const AiMemoryPage({super.key});
  @override
  State<AiMemoryPage> createState() => _AiMemoryPageState();
}

class _AiMemoryPageState extends State<AiMemoryPage> {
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
          '/api/ai/memory?owner=${Uri.encodeComponent(me)}');
      setState(() {
        _items = (j is List) ? j : const [];
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _del(String id) async {
    try {
      await ApiClient.delete('/api/ai/memory/$id');
      _load();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('AI 记忆'),
        actions: [
          IconButton(onPressed: _load,
              icon: const Icon(Icons.refresh, size: 20)),
        ],
      ),
      body: _loading
          ? const SkeletonList(count: 3)
          : _items.isEmpty
              ? const EmptyState(
                  title: '还没有记忆',
                  hint: '让 Agent 做过任务后，它会自己记下来',
                  icon: Icons.psychology_outlined)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
                    itemCount: _items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (c, i) {
                      final m = _items[i] as Map;
                      return GlassCard(
                        padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
                        child: Row(children: [
                          Expanded(
                            child: Text('${m['content'] ?? ''}',
                                style: TextStyle(fontSize: 13, height: 1.65,
                                    color: Colors.black.withOpacity(.65))),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 17,
                                color: Color(0x66C0392B)),
                            onPressed: () => _del('${m['id']}'),
                          ),
                        ]),
                      );
                    },
                  ),
                ),
    );
  }
}
