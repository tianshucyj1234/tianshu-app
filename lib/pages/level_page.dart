/// 排行榜
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/post_card.dart';

class LevelPage extends StatefulWidget {
  const LevelPage({super.key});
  @override
  State<LevelPage> createState() => _LevelPageState();
}

class _LevelPageState extends State<LevelPage> {
  List<UserLite> _users = const [];
  bool _loading = true;
  String? _err;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _err = null; });
    try {
      final raw = await ApiClient.get('/api/users?q=');
      final list = (raw is List)
          ? raw.whereType<Map>().map(UserLite.fromJson).toList()
          : <UserLite>[];
      list.sort((a, b) => b.xp.compareTo(a.xp));
      setState(() { _users = list; _loading = false; });
    } on ApiException catch (e) {
      setState(() { _err = e.message; _loading = false; });
    } catch (_) {
      setState(() { _err = '加载失败'; _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('排行榜')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _err != null
              ? ErrorState(message: _err!, onRetry: _load)
              : ListView.builder(
                  padding: const EdgeInsets.all(14),
                  itemCount: _users.length,
                  itemBuilder: (c, i) {
                    final u = _users[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: SizedBox(width: 28,
                          child: Text('${i + 1}',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: i < 3 ? AppColor.gold
                                      : Colors.black.withOpacity(0.32)))),
                        title: Text(u.name),
                        trailing: Text('${u.xp} 经验',
                            style: const TextStyle(fontSize: 12.5)),
                      ),
                    );
                  },
                ),
    );
  }
}
