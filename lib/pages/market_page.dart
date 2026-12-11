/// 插件市场：浏览、搜索、安装别人上架的插件
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';
import '../widgets/post_card.dart';

class MarketPage extends StatefulWidget {
  const MarketPage({super.key});
  @override
  State<MarketPage> createState() => _MarketPageState();
}

class _MarketPageState extends State<MarketPage> {
  List _items = const [];
  bool _loading = true;
  String? _err;
  final _q = TextEditingController();
  String _kind = 'all';

  @override
  void initState() { super.initState(); _load(); }

  @override
  void dispose() { _q.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() { _loading = true; _err = null; });
    try {
      final q = _q.text.trim();
      final path = q.isEmpty
          ? '/api/plugins/market'
          : '/api/plugins/market?q=${Uri.encodeComponent(q)}';
      final j = await ApiClient.get(path);
      setState(() { _items = (j is List) ? j : const []; _loading = false; });
    } on ApiException catch (e) {
      setState(() { _err = e.message; _loading = false; });
    } catch (_) {
      setState(() { _err = '加载失败'; _loading = false; });
    }
  }

  Future<void> _install(Map m) async {
    try {
      await ApiClient.post('/api/plugins/${m['id']}/install', {});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('已安装「${m['name']}」')));
      }
      _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('安装失败：$e')));
      }
    }
  }

  /// 顶部横幅：品牌感 + 统计
  Widget _hero() {
    final n = _items.length;
    final installs = _items.fold<int>(0, (a, e) {
      final v = (e as Map)['installs'];
      return a + (v is num ? v.toInt() : 0);
    });
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF3E6669), Color(0xFF6C9295)],
          ),
          boxShadow: [
            BoxShadow(color: const Color(0xFF3E6669).withOpacity(.28),
                blurRadius: 18, offset: const Offset(0, 8)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(
                width: 34, height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(.18),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.storefront_outlined,
                    size: 18, color: Colors.white),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text('插件市场',
                    style: TextStyle(fontSize: 17, letterSpacing: 2,
                        fontWeight: FontWeight.w600, color: Colors.white)),
              ),
            ]),
            const SizedBox(height: 14),
            Text('把能力装上，让 AI Agent 更强',
                style: TextStyle(fontSize: 11.5, height: 1.6,
                    color: Colors.white.withOpacity(.78))),
            const SizedBox(height: 16),
            Row(children: [
              _heroStat('$n', '个插件'),
              Container(width: 1, height: 22,
                  color: Colors.white.withOpacity(.18),
                  margin: const EdgeInsets.symmetric(horizontal: 18)),
              _heroStat('$installs', '次安装'),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _heroStat(String v, String l) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(v, style: const TextStyle(fontSize: 18,
          fontWeight: FontWeight.w600, color: Colors.white)),
      const SizedBox(height: 2),
      Text(l, style: TextStyle(fontSize: 10.5,
          color: Colors.white.withOpacity(.7))),
    ]);
  }

  /// 分类胶囊
  Widget _kindChips() {
    const kinds = {'all': '全部', 'tool': '工具', 'panel': '面板', 'agent': '智能体'};
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: kinds.entries.map((e) {
          final on = _kind == e.key;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => setState(() => _kind = e.key),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 7),
                decoration: BoxDecoration(
                  color: on ? const Color(0xFF3E6669) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: on
                      ? const Color(0xFF3E6669)
                      : Colors.black.withOpacity(.08)),
                ),
                child: Text(e.value, style: TextStyle(fontSize: 12.5,
                    fontWeight: on ? FontWeight.w600 : FontWeight.w400,
                    color: on ? Colors.white : const Color(0xFF466063))),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('插件市场'),
        actions: [
          IconButton(onPressed: _load,
              icon: const Icon(Icons.refresh, size: 20)),
        ],
      ),
      body: _loading
          ? const SkeletonList(count: 4)
          : Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: TextField(
                  controller: _q,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _load(),
                  style: const TextStyle(fontSize: 13.5),
                  decoration: InputDecoration(
                    hintText: '搜插件名字或用途',
                    prefixIcon: const Icon(Icons.search, size: 18),
                    suffixIcon: _q.text.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close, size: 16),
                            onPressed: () { _q.clear(); _load(); },
                          ),
                  ),
                ),
              ),
              _hero(),
              _kindChips(),
              Expanded(
                child: _err != null
                    ? ErrorState(message: _err!, onRetry: _load)
                    : _items.isEmpty
                        ? const EmptyState(
                            title: '市场里还没有插件',
                            hint: '在自己的插件里点「上架到市场」',
                            icon: Icons.storefront_outlined)
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
                              itemCount: (_kind == 'all'
                                  ? _items.length
                                  : _items.where((e) =>
                                      '${(e as Map)['kind']}' == _kind).length),
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (c, i) {
                                final shown = _kind == 'all'
                                    ? _items
                                    : _items.where((e) =>
                                        '${(e as Map)['kind']}' == _kind).toList();
                                if (shown.isEmpty) {
                                  return const SizedBox.shrink();
                                }
                                final m = shown[i] as Map;
                                return Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                        color: Colors.white.withOpacity(.6)),
                                  ),
                                  child: GlassCard(
                                  padding: const EdgeInsets.all(14),
                                  child: Row(children: [
                                    Container(
                                      width: 3, height: 40,
                                      margin: const EdgeInsets.only(right: 10),
                                      decoration: BoxDecoration(
                                        borderRadius:
                                            BorderRadius.circular(2),
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: i == 0
                                              ? const [Color(0xFFB08D3E),
                                                  Color(0xFFE8D9A8)]
                                              : const [Color(0xFF8FBFC2),
                                                  Color(0xFFD6E9EA)],
                                        ),
                                      ),
                                    ),
                                    Container(
                                      width: 40, height: 40,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFDCEBEC),
                                        borderRadius: BorderRadius.circular(11),
                                      ),
                                      child: const Icon(Icons.extension_outlined,
                                          size: 19, color: Color(0xFF2E4E50)),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text('${m['name'] ?? ''}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600)),
                                          const SizedBox(height: 4),
                                          Text(
                                              '${m['desc'] ?? '暂无说明'}',
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(fontSize: 11.5,
                                                  height: 1.5,
                                                  color: Colors.black
                                                      .withOpacity(0.45))),
                                          const SizedBox(height: 6),
                                          Text(
                                              '${m['owner'] ?? ''} · ${m['installs'] ?? 0} 次安装',
                                              style: AppText.meta),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    SizedBox(
                                      height: 34,
                                      child: FilledButton(
                                        style: FilledButton.styleFrom(
                                            padding: const EdgeInsets
                                                .symmetric(horizontal: 14),
                                            minimumSize: const Size(0, 34),
                                            textStyle: const TextStyle(
                                                fontSize: 12.5)),
                                        onPressed: () => _install(m),
                                        child: const Text('安装'),
                                      ),
                                    ),
                                  ]),
                                ),
                                );
                              },
                            ),
                          ),
              ),
            ]),
    );
  }
}
