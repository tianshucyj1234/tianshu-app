/// 活动厅：看活动、报名 / 取消
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';
import '../widgets/post_card.dart';
import 'event_works_page.dart';

class EventsPage extends StatefulWidget {
  const EventsPage({super.key});
  @override
  State<EventsPage> createState() => _EventsPageState();
}

class _EventsPageState extends State<EventsPage> {
  List _items = const [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final j = await ApiClient.get('/api/events');
      setState(() {
        _items = (j is List) ? j : const [];
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _toggle(Map e, bool joined) async {
    final me = SessionScope.of(context).name ?? '';
    try {
      await ApiClient.post(
          joined ? '/api/events/${e['id']}/quit' : '/api/events/${e['id']}/join',
          {'name': me});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(joined ? '已取消报名' : '报名成功')));
      _load();
    } on ApiException catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(err.message)));
    } catch (_) {}
  }

  String _when(Map e) {
    final s = (e['start_ts'] is num) ? (e['start_ts'] as num).toInt() : 0;
    if (s == 0) return '时间待定';
    final d = DateTime.fromMillisecondsSinceEpoch(s);
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.month}月${d.day}日 ${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('活动厅'), actions: [
        IconButton(onPressed: _load,
            icon: const Icon(Icons.refresh, size: 20)),
      ]),
      body: _loading
          ? const SkeletonList(count: 3)
          : _items.isEmpty
              ? const EmptyState(
                  title: '暂时没有活动',
                  hint: '管理员可以在管理端发起活动',
                  icon: Icons.event_available_outlined)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
                    itemCount: _items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (c, i) => _card(_items[i] as Map),
                  ),
                ),
    );
  }

  Widget _card(Map e) {
    final cap = (e['cap'] is num) ? (e['cap'] as num).toInt() : 0;
    final n = (e['signups'] is num) ? (e['signups'] as num).toInt() : 0;
    final full = cap > 0 && n >= cap;
    return GlassCard(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => EventWorksPage(
              eventId: '${e['id']}', title: '${e['title']}'))),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 42, height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFDCEBEC),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.event, size: 19,
                  color: Color(0xFF2E4E50)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${e['title']}', maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15.5,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text('${_when(e)} · ${e['place'] ?? '线上'}',
                      style: AppText.meta),
                ],
              ),
            ),
          ]),
          if ('${e['desc']}'.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('${e['desc']}', style: TextStyle(fontSize: 12.5,
                height: 1.65, color: Colors.black.withOpacity(.55))),
          ],
          const SizedBox(height: 14),
          Row(children: [
            Text(cap > 0 ? '$n / $cap 人' : '$n 人已报名',
                style: AppText.meta),
            const Spacer(),
            SizedBox(
              height: 34,
              child: _JoinButton(
                eventId: '${e['id']}',
                disabled: full,
                onToggle: (joined) => _toggle(e, joined),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

/// 报名按钮：自己查一次是否已报名
class _JoinButton extends StatefulWidget {
  final String eventId;
  final bool disabled;
  final ValueChanged<bool> onToggle;
  const _JoinButton({required this.eventId, required this.disabled,
      required this.onToggle});
  @override
  State<_JoinButton> createState() => _JoinButtonState();
}

class _JoinButtonState extends State<_JoinButton> {
  bool _joined = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  Future<void> _check() async {
    final me = SessionScope.of(context).name ?? '';
    try {
      final j = await ApiClient.get(
          '/api/events/${widget.eventId}/joined?name=${Uri.encodeComponent(me)}');
      if (!mounted) return;
      setState(() {
        _joined = (j is Map) && j['joined'] == true;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const SizedBox(width: 60, height: 32);
    }
    if (widget.disabled && !_joined) {
      return const Center(child: Text('名额已满',
          style: TextStyle(fontSize: 12, color: Color(0x66000000))));
    }
    return _joined
        ? OutlinedButton(
            style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                textStyle: const TextStyle(fontSize: 12.5)),
            onPressed: () async {
              widget.onToggle(true);
              if (mounted) setState(() => _joined = false);
            },
            child: const Text('已报名 · 取消'),
          )
        : FilledButton(
            style: FilledButton.styleFrom(
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                textStyle: const TextStyle(fontSize: 12.5)),
            onPressed: () async {
              widget.onToggle(false);
              if (mounted) setState(() => _joined = true);
            },
            child: const Text('报名'),
          );
  }
}
