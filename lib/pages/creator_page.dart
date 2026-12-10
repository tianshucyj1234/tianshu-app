/// 创作者中心：我的作品 + 上传入口
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/post_card.dart';
import 'game_page.dart';

class CreatorPage extends StatefulWidget {
  const CreatorPage({super.key});
  @override
  State<CreatorPage> createState() => _CreatorPageState();
}

class _CreatorPageState extends State<CreatorPage> {
  List _mine = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final me = SessionScope.of(context).name ?? '';
    try {
      final j = await ApiClient.get('/api/workshop');
      final list = (j is List) ? j : [];
      setState(() {
        _mine = list.where((w) => w is Map && '${w['author']}' == me).toList();
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('创作者中心'), actions: [
        IconButton(onPressed: _load, icon: const Icon(Icons.refresh, size: 20)),
      ]),
      body: _loading
          ? const SkeletonList(count: 3)
          : ListView(padding: const EdgeInsets.all(14), children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('上传作品',
                          style: TextStyle(fontSize: 14,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Text('支持 ZIP 包（含 index.html）或单个 HTML，'
                          '最大 1GB。上传后在网页版管理端审核。',
                          style: TextStyle(fontSize: 12.5, height: 1.7,
                              color: Colors.black.withOpacity(0.45))),
                      const SizedBox(height: 14),
                      SizedBox(width: double.infinity, height: 44,
                        child: OutlinedButton(
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text(
                                  'App 内上传作品下一版接入，先到网页版上传')));
                          },
                          child: const Text('选择文件'),
                        )),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text('我的作品（${_mine.length}）',
                  style: TextStyle(fontSize: 12,
                      color: Colors.black.withOpacity(0.42))),
              const SizedBox(height: 8),
              if (_mine.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 40),
                  child: Center(child: Text('还没有作品',
                      style: TextStyle(fontSize: 13,
                          color: Colors.black.withOpacity(0.3)))),
                )
              else
                ..._mine.map((w) {
                  final m = w as Map;
                  final pending = '${m['status']}' == 'pending';
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: Icon(
                          pending ? Icons.hourglass_empty : Icons.extension,
                          size: 20,
                          color: pending ? AppColor.gold : AppColor.ink),
                      title: Text('${m['name'] ?? ''}'),
                      subtitle: Text(
                          '${pending ? '审核中' : '已发布'} · '
                          '${m['plays'] ?? 0} 次游玩',
                          style: AppText.meta),
                      trailing: pending
                          ? null
                          : const Icon(Icons.play_arrow, size: 18),
                      onTap: pending ? null : () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => GamePage(
                              id: '${m['id']}', title: '${m['name'] ?? '作品'}'))),
                    ),
                  );
                }),
            ]),
    );
  }
}
