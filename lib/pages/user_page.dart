/// 用户主页：头像 / 称号 / 签名 / 他的帖子 / 加好友
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/models.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/badges.dart';
import '../widgets/glass.dart';
import '../widgets/post_card.dart';
import 'chat_page.dart';
import 'follow_page.dart';
import 'post_page.dart';

class UserPage extends StatefulWidget {
  final String name;
  const UserPage({super.key, required this.name});
  @override
  State<UserPage> createState() => _UserPageState();
}

class _UserPageState extends State<UserPage> {
  Map? _user;
  Map? _profile;
  List<Post> _posts = const [];
  List _comments = const [];
  bool _loading = true;
  bool _isMe = false;
  bool _sent = false;
  bool _following = false;
  int _followers = 0;
  bool _online = false;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final me = SessionScope.of(context).name ?? '';
    try {
      final us = await ApiClient.get(
          '/api/users?q=${Uri.encodeComponent(widget.name)}');
      Map? hit;
      if (us is List) {
        for (final x in us) {
          if (x is Map && '${x['name']}' == widget.name) hit = x;
        }
      }
      Map? pf;
      try {
        final p = await ApiClient.get(
            '/api/profile?name=${Uri.encodeComponent(widget.name)}');
        if (p is Map) pf = p;
      } catch (_) {}
      try {
        final on = await ApiClient.get('/api/online?limit=200');
        if (on is List) {
          setState(() => _online =
              on.any((e) => '$e' == widget.name));
        }
      } catch (_) {}
      try {
        final fs = await ApiClient.get(
            '/api/follow/status?me=${Uri.encodeComponent(me)}'
            '&target=${Uri.encodeComponent(widget.name)}');
        if (fs is Map) {
          setState(() {
            _following = fs['following'] == true;
            _followers = (fs['followers'] is num)
                ? (fs['followers'] as num).toInt() : 0;
          });
        }
      } catch (_) {}
      try {
        final cs = await ApiClient.get(
            '/api/user/comments?name=${Uri.encodeComponent(widget.name)}');
        if (cs is List) {
          setState(() => _comments = cs);
        }
      } catch (_) {}
      final ps = await ApiClient.get('/api/posts?limit=200');
      setState(() {
        _user = hit;
        _profile = pf;
        _isMe = me == widget.name;
        _posts = Post.listFrom(ps)
            .where((p) => p.author == widget.name)
            .toList();
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _openChat() async {
    final me = SessionScope.of(context).name ?? '';
    if (me.isEmpty) return;
    try {
      final j = await ApiClient.get(
          '/api/convs?member=${Uri.encodeComponent(me)}');
      Map? hit;
      if (j is List) {
        for (final c in j) {
          final m = c as Map;
          final mem = (m['members'] is List)
              ? (m['members'] as List).map((e) => '$e').toList()
              : <String>[];
          if (mem.contains(widget.name) && mem.length <= 2) hit = m;
        }
      }
      String convId;
      String convName;
      if (hit != null) {
        convId = '${hit['id']}';
        convName = '${hit['name']}';
      } else {
        final r = await ApiClient.post('/api/convs', {
          'name': '$me 与 ${widget.name}',
          'owner': me,
          'members': '$me,${widget.name}',
        });
        convId = '${(r as Map)['id']}';
        convName = '$me 与 ${widget.name}';
      }
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => ChatPage(convId: convId, title: convName)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('打开会话失败：$e')));
    }
  }

  Future<void> _toggleFollow() async {
    final me = SessionScope.of(context).name ?? '';
    if (me.isEmpty) return;
    try {
      final r = await ApiClient.post('/api/follow', {
        'name': me,
        'scope': widget.name,
      });
      if (r is Map) {
        setState(() {
          _following = r['following'] == true;
          _followers += _following ? 1 : -1;
          if (_followers < 0) _followers = 0;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('操作失败：$e')));
    }
  }

  Future<void> _addFriend() async {
    try {
      await ApiClient.post('/api/friends/request', {'name': widget.name});
      if (!mounted) return;
      setState(() => _sent = true);
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('已向 ${widget.name} 发送申请')));
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('失败：${e.message}')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('失败：$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.name;
    final xp = (_user?['xp'] is num) ? (_user!['xp'] as num).toInt() : 0;
    final no = _user?['no'];
    final avatar = '${_profile?['avatar'] ?? ''}';
    final bio = '${_profile?['bio'] ?? ''}';
    final title = '${_profile?['title'] ?? 'newbie'}';
    final badges = _profile?['badges'];
    final badgeList = (badges is List)
        ? badges.map((e) => '$e').toList()
        : <String>[];

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(name),
        actions: [
          IconButton(onPressed: _load,
              icon: const Icon(Icons.refresh, size: 20)),
        ],
      ),
      body: _loading
          ? const SkeletonList(count: 3)
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
                children: [
                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Stack(clipBehavior: Clip.none, children: [
                          CircleAvatar(
                            radius: 32,
                            backgroundColor: const Color(0xFFDCEBEC),
                            backgroundImage: avatar.isEmpty
                                ? null
                                : NetworkImage(ApiClient.mediaUrl(avatar)),
                            child: avatar.isEmpty
                                ? Text(
                                    name.isEmpty ? '?' : name.characters.first,
                                    style: const TextStyle(fontSize: 22,
                                        color: Color(0xFF2E4E50)))
                                : null,
                          ),
                          if (_online)
                            Positioned(right: 2, bottom: 2,
                              child: Container(
                                width: 13, height: 13,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF2E7D4F),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: Colors.white, width: 2),
                                ),
                              ),
                            ),
                          ]),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(name, style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600)),
                                const SizedBox(height: 6),
                                Row(children: [
                                  TitleChip(title: title),
                                  const SizedBox(width: 8),
                                  Text('$xp 经验', style: AppText.meta),
                                ]),
                                const SizedBox(height: 4),
                                GestureDetector(
                                  onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                          builder: (_) => const FollowPage())),
                                  child: Text(
                                      '编号 ${no ?? '-'} · $_followers 粉丝',
                                      style: AppText.meta),
                                ),
                              ],
                            ),
                          ),
                        ]),
                        if (bio.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Text(bio, style: TextStyle(fontSize: 13,
                              height: 1.7,
                              color: Colors.black.withOpacity(.62))),
                        ],
                        const SizedBox(height: 16),
                        Row(children: [
                          if (!_isMe) ...[
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _toggleFollow,
                                icon: Icon(
                                    _following
                                        ? Icons.check
                                        : Icons.add,
                                    size: 17),
                                label: Text(_following
                                    ? '已关注' : '关注'),
                              ),
                            ),
                            const SizedBox(width: 10),
                          ],
                          if (!_isMe)
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: _sent ? null : _addFriend,
                                icon: const Icon(Icons.person_add_alt, size: 17),
                                label: Text(_sent ? '已发送申请' : '加为好友'),
                              ),
                            ),
                          if (!_isMe) const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _openChat,
                              icon: const Icon(Icons.mail_outline, size: 17),
                              label: const Text('私信'),
                            ),
                          ),
                        ]),
                      ],
                    ),
                  ),
                  if (badgeList.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Text('勋章', style: AppText.section),
                    const SizedBox(height: 10),
                    MedalRow(ids: badgeList),
                  ],
                  const SizedBox(height: 20),
                  if (_comments.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Text('他的评论（${_comments.length}）', style: AppText.section),
                    const SizedBox(height: 10),
                    ..._comments.take(10).map((c) {
                      final m = c as Map;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: GlassCard(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${m['body'] ?? ''}',
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 13, height: 1.6,
                                      color: Colors.black.withOpacity(.65))),
                              const SizedBox(height: 6),
                              Text('来自「${m['post_title'] ?? '已删除的帖子'}」',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.meta),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                  const SizedBox(height: 18),
                  Text('他发的帖子（${_posts.length}）', style: AppText.section),
                  const SizedBox(height: 10),
                  if (_posts.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 28),
                      child: Center(
                        child: Text('还没有发过帖子',
                            style: TextStyle(fontSize: 12.5,
                                color: Colors.black.withOpacity(.3))),
                      ),
                    )
                  else
                    ..._posts.map((p) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: PostCard(
                            post: p,
                            onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                    builder: (_) => PostPage(post: p))),
                          ),
                        )),
                ],
              ),
            ),
    );
  }
}
