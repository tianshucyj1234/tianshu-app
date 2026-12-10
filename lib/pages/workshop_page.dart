/// 创意工坊列表
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../widgets/post_card.dart';
import 'game_page.dart';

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

  Future<void> _play(Map w) async {
    try {
      final j = await ApiClient.post('/api/workshop/${w['id']}/play', {});
      if (mounted) {
        showDialog(context: context, builder: (_) => AlertDialog(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.sheet)),
          title: Text('${w['name'] ?? '作品'}'),
          content: Text(
            '${w['desc'] ?? '无简介'}\n\n'
            '作者：${w['author'] ?? ''}\n'
            '游玩次数：${(j is Map ? j['plays'] : w['plays']) ?? 0}\n\n'
            '作品是 HTML 格式，在 App 内暂以只读方式展示，'
            '正式版会内置运行器。',
            style: const TextStyle(fontSize: 13, height: 1.7)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context),
                child: const Text('关闭')),
          ],
        ));
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('创意工坊'), actions: [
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
