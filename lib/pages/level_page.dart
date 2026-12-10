/// 等级与特权
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';
import '../widgets/post_card.dart';

class LevelPage extends StatefulWidget {
  const LevelPage({super.key});
  @override
  State<LevelPage> createState() => _LevelPageState();
}

class _LevelPageState extends State<LevelPage> {
  Map? _d;
  bool _loading = true;

  static const _names = ['枢', '璇', '玑', '权', '衡', '阳', '光'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final me = SessionScope.of(context).name ?? '';
    try {
      final j = await ApiClient.get(
          '/api/privileges?name=${Uri.encodeComponent(me)}');
      setState(() { _d = (j is Map) ? j : null; _loading = false; });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lv = (_d?['level'] is num) ? (_d!['level'] as num).toInt() : 0;
    final xp = (_d?['xp'] is num) ? (_d!['xp'] as num).toInt() : 0;
    final points = (_d?['points'] is num) ? (_d!['points'] as num).toInt() : 0;
    final toNext = (_d?['toNext'] is num) ? (_d!['toNext'] as num).toInt() : 0;
    final unlocked = (_d?['unlocked'] is List) ? _d!['unlocked'] as List : [];
    final locked = (_d?['locked'] is List) ? _d!['locked'] as List : [];

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('等级与特权')),
      body: _loading
          ? const SkeletonList(count: 2)
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 30),
              children: [
                GlassCard(
                  child: Column(children: [
                    Row(children: [
                      Container(
                        width: 56, height: 56,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [Color(0xFF3E6669), Color(0xFF6C9295)],
                          ),
                        ),
                        child: Text(_names[lv],
                            style: const TextStyle(fontSize: 24,
                                color: Colors.white)),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('第 ${lv + 1} 阶 · ${_names[lv]}',
                                style: const TextStyle(fontSize: 16,
                                    fontWeight: FontWeight.w600)),
                            const SizedBox(height: 6),
                            Text('$xp 经验 · $points 积分',
                                style: AppText.meta),
                          ],
                        ),
                      ),
                    ]),
                    if (toNext > 0) ...[
                      const SizedBox(height: 18),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: (xp % 1000) / 1000.0,
                          minHeight: 6,
                          backgroundColor: Colors.black.withOpacity(.06),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text('再 $toNext 经验升下一阶',
                            style: AppText.meta),
                      ),
                    ],
                  ]),
                ),
                const SizedBox(height: 20),
                Text('已解锁（${unlocked.length}）', style: AppText.section),
                const SizedBox(height: 10),
                ...unlocked.map((e) => _row((e as Map)['text'], true)),
                const SizedBox(height: 20),
                Text('未解锁（${locked.length}）', style: AppText.section),
                const SizedBox(height: 10),
                ...locked.map((e) {
                  final m = e as Map;
                  return _row('${m['text']}（第 ${(m['need'] as num) + 1} 阶）',
                      false);
                }),
                const SizedBox(height: 26),
                Text('经验只会增加，用于提升等级；积分可以消费，用于悬赏与购买。',
                    style: TextStyle(fontSize: 11.5, height: 1.7,
                        color: Colors.black.withOpacity(.4))),
              ],
            ),
    );
  }

  Widget _row(String text, bool on) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        Icon(on ? Icons.check_circle : Icons.lock_outline,
            size: 16,
            color: on ? const Color(0xFF2E7D4F)
                      : Colors.black.withOpacity(.25)),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: TextStyle(fontSize: 13,
            color: on ? AppColor.ink : Colors.black.withOpacity(.4)))),
      ]),
    );
  }
}
