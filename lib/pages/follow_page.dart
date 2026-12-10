/// 关注与粉丝列表
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';
import '../widgets/post_card.dart';
import 'user_page.dart';

class FollowPage extends StatefulWidget {
  const FollowPage({super.key});
  @override
  State<FollowPage> createState() => _FollowPageState();
}

class _FollowPageState extends State<FollowPage> {
  String _kind = 'following';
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
      final j = await ApiClient.get('/api/follow/list?me='
          '${Uri.encodeComponent(me)}&kind=$_kind');
      setState(() {
        _items = (j is List) ? j : const [];
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('关注'),
        actions: [
          IconButton(onPressed: _load,
              icon: const Icon(Icons.refresh, size: 20)),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(46),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Row(children: [
              _tab('following', '我关注的'),
              const SizedBox(width: 10),
              _tab('followers', '关注我的'),
            ]),
          ),
        ),
      ),
      body: _loading
          ? const SkeletonList(count: 3)
          : _items.isEmpty
              ? EmptyState(
                  title: _kind == 'following' ? '还没关注任何人' : '还没有粉丝',
                  hint: '在别人的主页点「关注」',
                  icon: Icons.person_search_outlined)
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
                  itemCount: _items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (c, i) {
                    final n = '${(_items[i] as Map)['name'] ?? ''}';
                    return GlassCard(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => UserPage(name: n))),
                      child: Row(children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: const Color(0xFFDCEBEC),
                          child: Text(n.isEmpty ? '?' : n.characters.first,
                              style: const TextStyle(fontSize: 14,
                                  color: Color(0xFF2E4E50))),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Text(n,
                            style: const TextStyle(fontSize: 14.5))),
                        const Icon(Icons.chevron_right, size: 16),
                      ]),
                    );
                  },
                ),
    );
  }

  Widget _tab(String key, String label) {
    final on = _kind == key;
    return Expanded(
      child: GestureDetector(
        onTap: () { setState(() => _kind = key); _load(); },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? const Color(0xFF3E6669) : Colors.white.withOpacity(.7),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: on
                ? const Color(0xFF3E6669) : Colors.black.withOpacity(.06)),
          ),
          child: Text(label, style: TextStyle(fontSize: 12.5,
              color: on ? Colors.white : AppColor.inkSoft)),
        ),
      ),
    );
  }
}
