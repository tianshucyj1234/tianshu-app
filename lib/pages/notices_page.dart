/// 公告列表
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/post_card.dart';

class NoticesPage extends StatefulWidget {
  const NoticesPage({super.key});
  @override
  State<NoticesPage> createState() => _NoticesPageState();
}

class _NoticesPageState extends State<NoticesPage> {
  List _items = [];
  bool _loading = true;
  String? _err;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _err = null; });
    try {
      final j = await ApiClient.get('/api/notices');
      setState(() { _items = (j is List) ? j : []; _loading = false; });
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
      appBar: AppBar(title: const Text('公告'), actions: [
        IconButton(onPressed: _load, icon: const Icon(Icons.refresh, size: 20)),
      ]),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _err != null
              ? ErrorState(message: _err!, onRetry: _load)
              : _items.isEmpty
                  ? const EmptyState(title: '还没有公告')
                  : ListView.separated(
                      padding: const EdgeInsets.all(14),
                      itemCount: _items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (c, i) {
                        final n = _items[i];
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${n['title'] ?? ''}',
                                    style: const TextStyle(fontSize: 15.5,
                                        fontWeight: FontWeight.w600)),
                                const SizedBox(height: 10),
                                Text('${n['body'] ?? ''}',
                                    style: const TextStyle(fontSize: 13.5,
                                        height: 1.8)),
                                const SizedBox(height: 10),
                                Text(timeAgo(
                                        (n['ts'] is num) ? (n['ts'] as num).toInt() : null),
                                    style: TextStyle(fontSize: 11.5,
                                        color: Colors.black.withOpacity(0.35))),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}
