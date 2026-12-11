/// 首页：大标题 + 搜索 + 分类 + 热议 + 卡片流（本地缓存优先）
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api.dart';
import '../core/models.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/compose_sheet.dart';
import '../widgets/post_card.dart';
import 'media_page.dart';
import 'notices_page.dart';
import 'post_page.dart';
import 'root_page.dart';
import 'search_page.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});
  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab>
    with AutomaticKeepAliveClientMixin {
  static const _diskKey = 'home_cache_v2';

  List<Post> _all = const [];
  List<Post> _posts = const [];
  List _hot = const [];
  bool _loading = true;
  String? _err;
  String _cat = '全部';

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _fromDisk();
    _load();
  }

  // ── 本地缓存：秒开 ──
  Future<void> _fromDisk() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final raw = sp.getString(_diskKey);
      if (raw == null || raw.isEmpty) return;
      final arr = jsonDecode(raw);
      if (arr is! List) return;
      final list = Post.listFrom(arr);
      if (!mounted || list.isEmpty) return;
      setState(() {
        _all = list;
        _posts = _filter(list);
        _loading = false;
      });
    } catch (_) {}
  }

  Future<void> _toDisk(dynamic raw) async {
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setString(_diskKey, jsonEncode(raw));
    } catch (_) {}
  }

  List<Post> _filter(List<Post> src) {
    switch (_cat) {
      case '热门':
        // 只看有讨论的，按「评论数」降序，没评论的不进热门
        final l = src.where((p) => p.replies > 0).toList()
          ..sort((a, b) => b.replies.compareTo(a.replies));
        return l;
      case '最新':
        // 纯时间倒序，忽略置顶
        final l = List<Post>.from(src)
          ..sort((a, b) => (b.ts ?? 0).compareTo(a.ts ?? 0));
        return l;
      default:
        // 全部：置顶优先，其余按时间
        final l = List<Post>.from(src)
          ..sort((a, b) {
            if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
            return (b.ts ?? 0).compareTo(a.ts ?? 0);
          });
        return l;
    }
  }

  Future<void> _load() async {
    if (_posts.isEmpty) setState(() { _loading = true; _err = null; });
    try {
      final raw = await ApiClient.get('/api/posts?limit=100');
      final list = Post.listFrom(raw);
      try {
        final h = await ApiClient.get('/api/hot?limit=3');
        if (h is List) setState(() => _hot = h);
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _all = list;
        _posts = _filter(list);
        _loading = false;
      });
      _toDisk(raw);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() { _err = e.message; _loading = false; });
    } catch (_) {
      if (!mounted) return;
      setState(() { _err = '加载失败'; _loading = false; });
    }
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 6) return '夜深了';
    if (h < 11) return '早上好';
    if (h < 14) return '中午好';
    if (h < 18) return '下午好';
    return '晚上好';
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final ok = await showModalBottomSheet<bool>(
            context: context, isScrollControlled: true,
            builder: (_) => const ComposeSheet(),
          );
          if (ok == true) _load();
        },
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: CustomScrollView(slivers: [
            SliverToBoxAdapter(child: _header()),
            SliverToBoxAdapter(child: _cats()),
            SliverToBoxAdapter(child: _hotCard()),
            if (_loading)
              const SliverToBoxAdapter(
                  child: SkeletonList(count: 3))
            else if (_err != null)
              SliverToBoxAdapter(
                  child: ErrorState(message: _err!, onRetry: _load))
            else if (_posts.isEmpty)
              const SliverToBoxAdapter(
                  child: EmptyState(
                      title: '还没有帖子', hint: '点右下角 + 发第一帖'))
            else ...[
              SliverToBoxAdapter(child: _sectionHeader()),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                    AppSpace.page, 0, AppSpace.page, 100),
                sliver: SliverList.separated(
                  itemCount: _posts.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (c, i) => PostCard(
                    post: _posts[i],
                    onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => PostPage(post: _posts[i]))),
                  ),
                ),
              ),
            ],
          ]),
        ),
      ),
    );
  }

  // ── 头部 ──
  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.page, 8, AppSpace.page, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            _iconBtn(Icons.menu_rounded, () {
              rootScaffoldKey.currentState?.openDrawer();
            }),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_greeting(), style: AppText.meta),
                  const SizedBox(height: 4),
                  const Text('天枢论坛', style: AppText.h1),
                ],
              ),
            ),
            _iconBtn(Icons.photo_library_outlined, () {
              Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const MediaPage()));
            }),
            const SizedBox(width: 6),
            _iconBtn(Icons.notifications_none_rounded, () {
              Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const NoticesPage()));
            }),
            const SizedBox(width: 6),
            _iconBtn(Icons.search_rounded, () {
              Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const SearchPage()));
            }),
          ]),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SearchPage())),
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(.85),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColor.line),
              ),
              child: Row(children: [
                Icon(Icons.search, size: 17,
                    color: Colors.black.withOpacity(0.28)),
                const SizedBox(width: 10),
                Text('搜帖子、用户',
                    style: TextStyle(fontSize: 13.5,
                        color: Colors.black.withOpacity(0.32))),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 38, height: 38,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(.85),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColor.line),
        ),
        child: Icon(icon, size: 18, color: AppColor.ink),
      ),
    );
  }

  // ── 分类 ──
  Widget _cats() {
    const items = ['全部', '热门', '最新'];
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(
            AppSpace.page, 6, AppSpace.page, 0),
        children: items.map((t) {
          final on = _cat == t;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _cat = t;
                  _posts = _filter(_all);
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 7),
                decoration: BoxDecoration(
                  color: on ? AppColor.ink : Colors.white.withOpacity(.85),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                      color: on ? AppColor.ink
                                : Colors.black.withOpacity(.06)),
                ),
                child: Text(t, style: TextStyle(fontSize: 12.5,
                    fontWeight: on ? FontWeight.w600 : FontWeight.w400,
                    color: on ? Colors.white : AppColor.inkSoft)),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── 今日热议 ──
  void _openHot(Map m) {
    final p = Post.fromJson(Map<String, dynamic>.from(m));
    Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => PostPage(post: p)));
  }

  Widget _hotCard() {
    if (_hot.isEmpty) return const SizedBox.shrink();
    final first = _hot.first as Map;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openHot(first),
      child: Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpace.page, 10, AppSpace.page, 4),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Color(0xFF3E6669), Color(0xFF6C9295)],
          ),
          boxShadow: [
            BoxShadow(color: const Color(0xFF3E6669).withOpacity(.22),
                blurRadius: 16, offset: const Offset(0, 6)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Icon(Icons.local_fire_department,
                  size: 15, color: Colors.white),
              const SizedBox(width: 6),
              Text('今日热议',
                  style: TextStyle(fontSize: 11.5, letterSpacing: 1,
                      color: Colors.white.withOpacity(.9))),
              const Spacer(),
              Text('${_hot.length} 条',
                  style: TextStyle(fontSize: 10.5,
                      color: Colors.white.withOpacity(.65))),
            ]),
            const SizedBox(height: 10),
            Text('${first['title'] ?? ''}',
                maxLines: 2, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 15, height: 1.45,
                    fontWeight: FontWeight.w600, color: Colors.white)),
            const SizedBox(height: 8),
            Text('${first['author'] ?? ''} · '
                '${first['replies'] ?? 0} 评论 · ${first['likes'] ?? 0} 赞',
                style: TextStyle(fontSize: 11,
                    color: Colors.white.withOpacity(.72))),
          ],
        ),
      ),
      ),
    );
  }

  Widget _sectionHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpace.page, 14, AppSpace.page, 10),
      child: Row(children: [
        Text(_cat, style: const TextStyle(fontSize: 14.5,
            fontWeight: FontWeight.w600, color: AppColor.ink)),
        const SizedBox(width: 8),
        Text('${_posts.length} 篇', style: AppText.meta),
      ]),
    );
  }
}
