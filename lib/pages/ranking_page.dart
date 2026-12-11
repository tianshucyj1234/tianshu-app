/// 排行榜：按经验排名
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';
import '../widgets/post_card.dart';
import 'user_page.dart';

class RankingPage extends StatefulWidget {
  const RankingPage({super.key});
  @override
  State<RankingPage> createState() => _RankingPageState();
}

class _RankingPageState extends State<RankingPage> {
  List _users = const [];
  List _top = const [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final u = await ApiClient.get('/api/users');
      final t = await ApiClient.get('/api/hot?limit=5');
      final list = (u is List) ? List<Map>.from(u) : <Map>[];
      list.sort((a, b) => ((b['xp'] ?? 0) as num)
          .compareTo((a['xp'] ?? 0) as num));
      setState(() {
        _users = list;
        _top = (t is List) ? t : const [];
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
      appBar: AppBar(title: const Text('排行榜'), actions: [
        IconButton(onPressed: _load,
            icon: const Icon(Icons.refresh, size: 20)),
      ]),
      body: _loading
          ? const SkeletonList(count: 3)
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
                children: [
                  Text('经验榜', style: AppText.section),
                  const SizedBox(height: 10),
                  if (_users.isEmpty)
                    const EmptyState(title: '还没有数据',
                        icon: Icons.leaderboard_outlined)
                  else
                    ...List.generate(_users.length, (i) {
                      final u = _users[i];
                      final name = '${u['name'] ?? ''}';
                      final xp = (u['xp'] is num)
                          ? (u['xp'] as num).toInt() : 0;
                      final medal = i == 0
                          ? const Color(0xFFB08D3E)
                          : i == 1
                              ? const Color(0xFF8A9BA0)
                              : i == 2
                                  ? const Color(0xFFA9744F)
                                  : null;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: GlassCard(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          onTap: name.isEmpty
                              ? null
                              : () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                      builder: (_) => UserPage(name: name))),
                          child: Row(children: [
                            SizedBox(
                              width: 26,
                              child: Text('${i + 1}',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: medal ??
                                          Colors.black.withOpacity(.35))),
                            ),
                            const SizedBox(width: 6),
                            ClipOval(
                              child: SizedBox(
                                width: 34, height: 34,
                                child: ('${u['avatar'] ?? ''}').isEmpty
                                    ? Container(
                                        color: const Color(0xFFDCEBEC),
                                        alignment: Alignment.center,
                                        child: Text(
                                            name.isEmpty
                                                ? '?' : name.characters.first,
                                            style: const TextStyle(
                                                fontSize: 13,
                                                color: Color(0xFF2E4E50))),
                                      )
                                    : Image.network(
                                        ApiClient.mediaUrl('${u['avatar']}'),
                                        fit: BoxFit.cover,
                                        errorBuilder: (c, e, st) => Container(
                                          color: const Color(0xFFDCEBEC),
                                          alignment: Alignment.center,
                                          child: Text(
                                              name.isEmpty
                                                  ? '?' : name.characters.first,
                                              style: const TextStyle(
                                                  fontSize: 13,
                                                  color: Color(0xFF2E4E50))),
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: Text(name,
                                style: const TextStyle(fontSize: 14.5))),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text('$xp 经验',
                                    style: const TextStyle(fontSize: 11.5)),
                                Text('${u['points'] ?? 0} 积分',
                                    style: AppText.meta),
                              ],
                            ),
                          ]),
                        ),
                      );
                    }),
                  const SizedBox(height: 22),
                  Text('热门内容', style: AppText.section),
                  const SizedBox(height: 10),
                  if (_top.isEmpty)
                    Text('暂无', style: AppText.meta)
                  else
                    ..._top.map((e) {
                      final m = e as Map;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: GlassCard(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          child: Row(children: [
                            Expanded(child: Text('${m['title'] ?? ''}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13))),
                            Text('${m['replies'] ?? 0} 评',
                                style: AppText.meta),
                          ]),
                        ),
                      );
                    }),
                ],
              ),
            ),
    );
  }
}
