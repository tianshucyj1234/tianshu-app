/// 积分市场：发布信息/资源，用积分交易（管理员审核后上架）
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';
import '../widgets/post_card.dart';

class PointsMarketPage extends StatefulWidget {
  const PointsMarketPage({super.key});
  @override
  State<PointsMarketPage> createState() => _PointsMarketPageState();
}

class _PointsMarketPageState extends State<PointsMarketPage> {
  List _items = const [];
  bool _loading = true;
  bool _mine = false;
  int _points = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final me = SessionScope.of(context).name ?? '';
    setState(() => _loading = true);
    try {
      final j = await ApiClient.get(_mine
          ? '/api/market?mine=${Uri.encodeComponent(me)}'
          : '/api/market');
      final p = await ApiClient.get(
          '/api/points?name=${Uri.encodeComponent(me)}');
      setState(() {
        _items = (j is List) ? j : const [];
        _points = (p is Map && p['points'] is num)
            ? (p['points'] as num).toInt() : 0;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _post() async {
    final t = TextEditingController();
    final d = TextEditingController();
    final pr = TextEditingController(text: '20');
    final c = TextEditingController();
    final b = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('发布商品 / 信息'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: t,
                decoration: const InputDecoration(hintText: '标题（必填）')),
            const SizedBox(height: 10),
            TextField(controller: d,
                decoration: const InputDecoration(hintText: '一句话说明')),
            const SizedBox(height: 10),
            TextField(controller: pr, keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                    hintText: '价格（积分）', prefixIcon: Icon(Icons.savings_outlined))),
            const SizedBox(height: 10),
            TextField(controller: c,
                decoration: const InputDecoration(hintText: '联系方式（购买后可见）')),
            const SizedBox(height: 10),
            TextField(controller: b, maxLines: 5,
                decoration: const InputDecoration(
                    hintText: '正文 / 内容（购买后可见）')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false),
              child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true),
              child: const Text('提交审核')),
        ],
      ),
    );
    if (ok != true || t.text.trim().isEmpty) return;
    try {
      await ApiClient.post('/api/market/submit', {
        'title': t.text.trim(),
        'desc': d.text.trim(),
        'price': int.tryParse(pr.text.trim()) ?? 10,
        'contact': c.text.trim(),
        'body': b.text.trim(),
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已提交，等待管理员审核')));
      setState(() => _mine = true);
      _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('提交失败：${e.message}')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('提交失败：$e')));
    }
  }

  Future<void> _buy(Map m) async {
    final me = SessionScope.of(context).name ?? '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('用 ${m['price']} 积分购买？'),
        content: Text('${m['title']}\n\n购买后可见联系方式与内容。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false),
              child: const Text('再想想')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true),
              child: const Text('确认购买')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final r = await ApiClient.post(
          '/api/market/${m['id']}/buy', {'name': me});
      if (!mounted) return;
      final contact = (r is Map) ? '${r['contact'] ?? ''}' : '';
      final body = (r is Map) ? '${r['body'] ?? ''}' : '';
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('购买成功'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (contact.isNotEmpty) ...[
                  const Text('联系方式', style: TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  SelectableText(contact),
                  const SizedBox(height: 12),
                ],
                if (body.isNotEmpty) ...[
                  const Text('内容', style: TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  SelectableText(body),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx),
                child: const Text('关闭')),
          ],
        ),
      );
      _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('购买失败：${e.message}')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('购买失败：$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('市场'),
        actions: [
          TextButton(
            onPressed: () { setState(() => _mine = !_mine); _load(); },
            child: Text(_mine ? '看全部' : '我的发布',
                style: const TextStyle(fontSize: 13)),
          ),
          IconButton(onPressed: _load,
              icon: const Icon(Icons.refresh, size: 20)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _post,
        icon: const Icon(Icons.add_business, size: 18),
        label: const Text('发布'),
      ),
      body: _loading
          ? const SkeletonList(count: 3)
          : Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                child: GlassCard(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 18, vertical: 12),
                  child: Row(children: [
                    const Icon(Icons.savings_outlined,
                        size: 18, color: Color(0xFF2E4E50)),
                    const SizedBox(width: 10),
                    Text('$_points 积分',
                        style: const TextStyle(fontSize: 15,
                            fontWeight: FontWeight.w600)),
                    const Spacer(),
                    Text('积分可交易，经验不可',
                        style: TextStyle(fontSize: 11,
                            color: Colors.black.withOpacity(.4))),
                  ]),
                ),
              ),
              Expanded(
                child: _items.isEmpty
                    ? EmptyState(
                        title: _mine ? '你还没发布' : '市场还是空的',
                        hint: '点右下角「发布」，卖信息或资源',
                        icon: Icons.storefront_outlined)
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                          itemCount: _items.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (c, i) =>
                              _card(_items[i] as Map),
                        ),
                      ),
              ),
            ]),
    );
  }

  Widget _card(Map m) {
    final sold = '${m['status']}' == 'sold';
    final pending = '${m['status']}' == 'pending';
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text('${m['title']}',
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15,
                      fontWeight: FontWeight.w600)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFDCEBEC),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text('${m['price']} 积分',
                  style: const TextStyle(fontSize: 11,
                      color: Color(0xFF2E4E50))),
            ),
          ]),
          if ('${m['desc']}'.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('${m['desc']}',
                maxLines: 2, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, height: 1.55,
                    color: Colors.black.withOpacity(.5))),
          ],
          const SizedBox(height: 12),
          Row(children: [
            Text('${m['seller']}', style: AppText.meta),
            const Spacer(),
            if (pending)
              const Text('审核中', style: TextStyle(fontSize: 11,
                  color: Color(0xFFB08D3E)))
            else if (sold)
              const Text('已售出', style: TextStyle(fontSize: 11,
                  color: Color(0x66000000)))
            else
              SizedBox(
                height: 32,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 32),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      textStyle: const TextStyle(fontSize: 12)),
                  onPressed: () => _buy(m),
                  child: const Text('购买'),
                ),
              ),
          ]),
        ],
      ),
    );
  }
}
