/// 作品存档：画过、导出过的都在这里
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../widgets/post_card.dart';
import 'media_viewer_page.dart';

class ArchivePage extends StatefulWidget {
  const ArchivePage({super.key});
  @override
  State<ArchivePage> createState() => _ArchivePageState();
}

class _ArchivePageState extends State<ArchivePage> {
  List _items = const [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final raw = sp.getString('my_works');
      final arr = (raw == null || raw.isEmpty) ? [] : jsonDecode(raw);
      if (!mounted) return;
      setState(() {
        _items = (arr is List) ? arr : const [];
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _clear() async {
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.remove('my_works');
      _load();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('作品存档'),
        actions: [
          if (_items.isNotEmpty)
            TextButton(onPressed: _clear,
                child: const Text('清空', style: TextStyle(fontSize: 13))),
        ],
      ),
      body: _loading
          ? const SkeletonList(count: 3)
          : _items.isEmpty
              ? const EmptyState(
                  title: '还没有作品',
                  hint: '在画板导出后会自动进这里',
                  icon: Icons.collections_outlined)
              : GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: .86,
                  ),
                  itemCount: _items.length,
                  itemBuilder: (c, i) {
                    final m = _items[i] as Map;
                    final url = '${m['url'] ?? ''}';
                    return GestureDetector(
                      onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => MediaViewerPage(url: url))),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          color: const Color(0xFFDCE7E7),
                          child: Image.network(
                            ApiClient.mediaUrl(url),
                            fit: BoxFit.cover,
                            errorBuilder: (c, e, st) => const Icon(
                                Icons.broken_image_outlined, size: 26),
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
