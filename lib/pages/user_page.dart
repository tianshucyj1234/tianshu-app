/// 用户主页
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/post_card.dart';

class UserPage extends StatefulWidget {
  final String name;
  const UserPage({super.key, required this.name});
  @override
  State<UserPage> createState() => _UserPageState();
}

class _UserPageState extends State<UserPage> {
  Map? _profile;
  List<Post> _posts = const [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final us = await ApiClient.get(
          '/api/users?q=${Uri.encodeComponent(widget.name)}');
      Map? hit;
      if (us is List) {
        for (final x in us) {
          if (x is Map && x['name'] == widget.name) hit = x;
        }
      }
      final ps = await ApiClient.get('/api/posts');
      final mine = Post.listFrom(ps)
          .where((p) => p.author == widget.name).toList();
      setState(() {
        _profile = hit;
        _posts = mine;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.name;
    final xp = (_profile?['xp'] is num) ? (_profile!['xp'] as num).toInt() : 0;
    final no = _profile?['no'];
    return Scaffold(
      appBar: AppBar(title: Text(name)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.all(16), children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(children: [
                    CircleAvatar(radius: 28,
                      child: Text(name.characters.first,
                          style: const TextStyle(fontSize: 20))),
                    const SizedBox(width: 16),
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: const TextStyle(fontSize: 18,
                            fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        Text('经验 $xp${no != null ? ' · 编号 $no' : ''} · ${_posts.length} 帖',
                            style: TextStyle(fontSize: 12.5,
                                color: Colors.black.withOpacity(0.45))),
                      ],
                    )),
                  ]),
                ),
              ),
              const SizedBox(height: 18),
              Text('TA 的帖子', style: TextStyle(fontSize: 13,
                  color: Colors.black.withOpacity(0.45))),
              const SizedBox(height: 10),
              if (_posts.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 30),
                  child: Center(child: Text('还没有发过帖',
                      style: TextStyle(fontSize: 13,
                          color: Colors.black.withOpacity(0.3)))),
                )
              else
                ..._posts.map((p) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: PostCard(post: p),
                )),
            ]),
    );
  }
}
