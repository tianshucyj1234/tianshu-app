/// 创意工坊列表
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../widgets/post_card.dart';
import 'game_page.dart';
import 'creator_page.dart';
import 'agent_page.dart';

class WorkshopPage extends StatefulWidget {
  const WorkshopPage({super.key});
  @override
  State<WorkshopPage> createState() => _WorkshopPageState();
}

class _WorkshopPageState extends State<WorkshopPage> {
  List _items = [];
  bool _loading = true;
  String? _err;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _err = null; });
    try {
      final j = await ApiClient.get('/api/workshop');
      final list = (j is List) ? j : [];
      setState(() {
        _items = list.where((x) => x is Map && x['status'] != 'pending').toList();
        _loading = false;
      });
    } on ApiException catch (e) {
      setState(() { _err = e.message; _loading = false; });
    } catch (_) {
      setState(() { _err = '加载失败'; _loading = false; });
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const CreatorPage())),
        icon: const Icon(Icons.upload_file, size: 18),
        label: const Text('上传作品'),
      ),
      appBar: AppBar(title: const Text('创意工坊'), actions: [
        IconButton(
          tooltip: '让 AI 帮你找作品',
          icon: const Icon(Icons.auto_awesome, size: 19),
          onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AgentPage())),
        ),
        IconButton(onPressed: _load, icon: const Icon(Icons.refresh, size: 20)),
      ]),
      body: _loading
          ? const SkeletonList(count: 3)
          : _err != null
              ? ErrorState(message: _err!, onRetry: _load)
              : _items.isEmpty
                  ? const EmptyState(title: '还没有作品',
                      hint: '去网页版上传你的 HTML 小游戏',
                      icon: Icons.extension_outlined)
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: GridView.builder(
                        padding: const EdgeInsets.all(14),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.82,
                        ),
                        itemCount: _items.length,
                        itemBuilder: (c, i) {
                          final w = _items[i] as Map;
                          return Card(
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () {
                                Navigator.of(context).push(MaterialPageRoute(
                                  builder: (_) => GamePage(
                                      id: '${w['id']}',
                                      title: '${w['name'] ?? '作品'}')));
                              },
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AspectRatio(
                                    aspectRatio: 1.45,
                                    child: Container(
                                      color: const Color(0xFFF1EDE3),
                                      alignment: Alignment.center,
                                      child: const Icon(
                                          Icons.sports_esports_outlined,
                                          size: 30,
                                          color: Color(0x33000000)),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text('${w['name'] ?? ''}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w600)),
                                        const SizedBox(height: 6),
                                        Text('${w['plays'] ?? 0} 次游玩',
                                            style: AppText.meta),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
