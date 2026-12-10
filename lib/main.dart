import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

// ═══════════════ 接口层 ═══════════════
class Api {
  static const String base = 'https://www.tianshucyj.top:8443';
  static String? token;
  static String? me;

  static Future<void> load() async {
    final sp = await SharedPreferences.getInstance();
    token = sp.getString('token');
    me = sp.getString('me');
  }

  static Future<void> save(String t, String n) async {
    token = t; me = n;
    final sp = await SharedPreferences.getInstance();
    await sp.setString('token', t);
    await sp.setString('me', n);
  }

  static Future<void> logout() async {
    token = null; me = null;
    final sp = await SharedPreferences.getInstance();
    await sp.remove('token'); await sp.remove('me');
  }

  static Map<String, String> get _h => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  static Future<dynamic> get(String p) async {
    final r = await http.get(Uri.parse('$base$p'), headers: _h)
        .timeout(const Duration(seconds: 15));
    return jsonDecode(utf8.decode(r.bodyBytes));
  }

  static Future<dynamic> post(String p, Map<String, dynamic> b) async {
    final r = await http.post(Uri.parse('$base$p'),
            headers: _h, body: jsonEncode(b))
        .timeout(const Duration(seconds: 20));
    return jsonDecode(utf8.decode(r.bodyBytes));
  }

  static Future<Map<String, dynamic>> auth(
      String path, String name, String pw, [String phone = '']) async {
    try {
      final j = await post(path, {'name': name, 'pw': pw, 'phone': phone});
      if (j is Map && j['token'] != null) {
        await save(j['token'], j['name'] ?? name);
        return {'ok': true};
      }
      return {'ok': false, 'msg': (j is Map ? j['detail'] : null) ?? '失败'};
    } catch (e) {
      return {'ok': false, 'msg': '网络错误：$e'};
    }
  }
}

// ═══════════════ 常量 ═══════════════
const boards = [
  {'id': 'general', 'name': '综合', 'desc': '什么都能聊'},
  {'id': 'tech', 'name': '技术', 'desc': '代码与工具'},
  {'id': 'share', 'name': '分享', 'desc': '作品与资源'},
  {'id': 'meta', 'name': '站务', 'desc': '公告与规则'},
];

String boardName(String id) {
  for (final b in boards) { if (b['id'] == id) return b['name']!; }
  return id;
}

String fmtTime(dynamic ts) {
  if (ts == null) return '';
  final d = DateTime.fromMillisecondsSinceEpoch((ts as num).toInt());
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return '刚刚';
  if (diff.inHours < 1) return '${diff.inMinutes} 分钟前';
  if (diff.inDays < 1) return '${diff.inHours} 小时前';
  if (diff.inDays < 30) return '${diff.inDays} 天前';
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

// ═══════════════ 入口 ═══════════════
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Api.load();
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '天枢论坛',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF7F5EF),
        colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF1B1815), brightness: Brightness.light),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF7F5EF),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
        ),
      ),
      home: Api.token == null ? const LoginPage() : const RootPage(),
    );
  }
}

// ═══════════════ 登录 ═══════════════
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _n = TextEditingController();
  final _p = TextEditingController();
  final _ph = TextEditingController();
  bool _reg = false, _busy = false;
  String? _err;

  Future<void> _go() async {
    setState(() { _busy = true; _err = null; });
    final r = await Api.auth(
      _reg ? '/api/auth/register' : '/api/auth/login',
      _n.text.trim(), _p.text, _ph.text.trim(),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (r['ok'] == true) {
      Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const RootPage()));
    } else {
      setState(() => _err = '${r['msg']}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('天枢论坛',
                  style: TextStyle(fontSize: 40, letterSpacing: 10)),
              const SizedBox(height: 8),
              Text('TIANSHU FORUM',
                  style: TextStyle(fontSize: 11, letterSpacing: 5,
                      color: Colors.black.withOpacity(0.45))),
              const SizedBox(height: 36),
              TextField(controller: _n,
                  decoration: const InputDecoration(
                      labelText: '用户名', border: OutlineInputBorder())),
              const SizedBox(height: 14),
              TextField(controller: _p, obscureText: true,
                  decoration: const InputDecoration(
                      labelText: '密码', border: OutlineInputBorder())),
              if (_reg) ...[
                const SizedBox(height: 14),
                TextField(controller: _ph, maxLength: 11,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                        labelText: '手机号（一证一号）',
                        border: OutlineInputBorder())),
              ],
              if (_err != null) ...[
                const SizedBox(height: 12),
                Text(_err!, style: const TextStyle(color: Colors.red)),
              ],
              const SizedBox(height: 22),
              SizedBox(width: double.infinity, height: 50,
                child: FilledButton(
                  onPressed: _busy ? null : _go,
                  child: Text(_busy ? '请稍候…' : (_reg ? '注册并登录' : '登录')),
                )),
              TextButton(
                onPressed: () => setState(() => _reg = !_reg),
                child: Text(_reg ? '已有账号，去登录' : '没有账号，去注册'),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

// ═══════════════ 主框架（底部四页） ═══════════════
class RootPage extends StatefulWidget {
  const RootPage({super.key});
  @override
  State<RootPage> createState() => _RootPageState();
}

class _RootPageState extends State<RootPage> {
  int _idx = 0;
  final _pages = const [HomeTab(), BoardsTab(), MessagesTab(), MeTab()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _idx, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _idx,
        onDestinationSelected: (i) => setState(() => _idx = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home), label: '首页'),
          NavigationDestination(icon: Icon(Icons.grid_view_outlined),
              selectedIcon: Icon(Icons.grid_view), label: '板块'),
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline),
              selectedIcon: Icon(Icons.chat_bubble), label: '消息'),
          NavigationDestination(icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person), label: '我的'),
        ],
      ),
    );
  }
}

// ═══════════════ 首页 ═══════════════
class HomeTab extends StatefulWidget {
  const HomeTab({super.key});
  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  List _posts = [];
  bool _loading = true;
  String? _err;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _err = null; });
    try {
      final j = await Api.get('/api/posts');
      setState(() { _posts = (j is List) ? j : []; _loading = false; });
    } catch (e) {
      setState(() { _err = '加载失败：$e'; _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('天枢论坛', style: TextStyle(letterSpacing: 4)),
        actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh))],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final ok = await showModalBottomSheet<bool>(
            context: context,
            isScrollControlled: true,
            builder: (_) => const ComposeSheet(),
          );
          if (ok == true) _load();
        },
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _err != null
              ? Center(child: Text(_err!))
              : _posts.isEmpty
                  ? const Center(child: Text('还没有帖子\n点右下角 + 发第一帖'))
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(14, 8, 14, 90),
                        itemCount: _posts.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (c, i) => PostCard(
                          post: _posts[i],
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => PostPage(id: '${_posts[i]['id']}')),
                          ),
                        ),
                      ),
                    ),
    );
  }
}

// ═══════════════ 帖子卡片 ═══════════════
class PostCard extends StatelessWidget {
  final Map post;
  final VoidCallback? onTap;
  const PostCard({super.key, required this.post, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.black.withOpacity(0.08)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${post['title'] ?? ''}',
                  style: const TextStyle(fontSize: 16,
                      fontWeight: FontWeight.w600, height: 1.4)),
              const SizedBox(height: 8),
              Text('${post['body'] ?? ''}', maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(height: 1.7, fontSize: 13.5,
                      color: Colors.black.withOpacity(0.55))),
              const SizedBox(height: 12),
              Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1EDE3),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(boardName('${post['board'] ?? ''}'),
                      style: const TextStyle(fontSize: 11)),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(
                  '${post['author'] ?? ''} · ${post['replies'] ?? 0} 评论 · ${fmtTime(post['ts'])}',
                  style: TextStyle(fontSize: 11.5,
                      color: Colors.black.withOpacity(0.38)),
                  overflow: TextOverflow.ellipsis,
                )),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════ 发帖 ═══════════════
class ComposeSheet extends StatefulWidget {
  final String defaultBoard;
  const ComposeSheet({super.key, this.defaultBoard = 'general'});
  @override
  State<ComposeSheet> createState() => _ComposeSheetState();
}

class _ComposeSheetState extends State<ComposeSheet> {
  final _t = TextEditingController();
  final _b = TextEditingController();
  late String _board = widget.defaultBoard;
  bool _busy = false;

  Future<void> _send() async {
    if (_t.text.trim().length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('标题至少 2 个字')));
      return;
    }
    setState(() => _busy = true);
    try {
      await Api.post('/api/posts', {
        'board': _board,
        'title': _t.text.trim(),
        'body': _b.text.trim().isEmpty ? _t.text.trim() : _b.text.trim(),
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('发布失败：$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 18, right: 18, top: 18),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          const Text('发新帖', style: TextStyle(fontSize: 16,
              fontWeight: FontWeight.w600)),
          const Spacer(),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
        ]),
        Wrap(spacing: 8, children: boards.map((b) => ChoiceChip(
          label: Text(b['name']!),
          selected: _board == b['id'],
          onSelected: (_) => setState(() => _board = b['id']!),
        )).toList()),
        const SizedBox(height: 12),
        TextField(controller: _t,
            decoration: const InputDecoration(
                labelText: '标题', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        TextField(controller: _b, maxLines: 6,
            decoration: const InputDecoration(
                labelText: '正文', border: OutlineInputBorder(),
                alignLabelWithHint: true)),
        const SizedBox(height: 16),
        SizedBox(width: double.infinity, height: 46,
          child: FilledButton(
            onPressed: _busy ? null : _send,
            child: Text(_busy ? '发布中…' : '发布'),
          )),
        const SizedBox(height: 12),
      ]),
    );
  }
}

// ═══════════════ 帖子详情 ═══════════════
class PostPage extends StatefulWidget {
  final String id;
  const PostPage({super.key, required this.id});
  @override
  State<PostPage> createState() => _PostPageState();
}

class _PostPageState extends State<PostPage> {
  Map? _p;
  List _rs = [];
  bool _loading = true;
  final _reply = TextEditingController();
  bool _sending = false;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final ps = await Api.get('/api/posts');
      final list = (ps is List) ? ps : [];
      Map? hit;
      for (final x in list) { if ('${x['id']}' == widget.id) hit = x; }
      final rs = await Api.get('/api/posts/${widget.id}/replies');
      setState(() {
        _p = hit; _rs = (rs is List) ? rs : []; _loading = false;
      });
    } catch (e) { setState(() => _loading = false); }
  }

  Future<void> _send() async {
    final txt = _reply.text.trim();
    if (txt.isEmpty) return;
    setState(() => _sending = true);
    try {
      await Api.post('/api/posts/${widget.id}/replies', {'body': txt});
      _reply.clear();
      await _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('评论失败：$e')));
    }
    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('帖子')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _p == null
              ? const Center(child: Text('帖子不存在或已删除'))
              : Column(children: [
                  Expanded(
                    child: ListView(padding: const EdgeInsets.all(18), children: [
                      Text('${_p!['title'] ?? ''}',
                          style: const TextStyle(fontSize: 22,
                              fontWeight: FontWeight.w600, height: 1.4)),
                      const SizedBox(height: 10),
                      Text('${_p!['author'] ?? ''} · ${fmtTime(_p!['ts'])}',
                          style: TextStyle(fontSize: 12,
                              color: Colors.black.withOpacity(0.45))),
                      const SizedBox(height: 20),
                      Text('${_p!['body'] ?? ''}',
                          style: const TextStyle(fontSize: 15, height: 1.9)),
                      const Divider(height: 44),
                      Text('${_rs.length} 条评论',
                          style: TextStyle(fontSize: 13,
                              color: Colors.black.withOpacity(0.4))),
                      const SizedBox(height: 12),
                      ..._rs.map((r) => Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(radius: 14,
                              child: Text(
                                  '${r['author'] ?? '?'}'.characters.first,
                                  style: const TextStyle(fontSize: 11))),
                            const SizedBox(width: 10),
                            Expanded(child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${r['author'] ?? ''}',
                                    style: TextStyle(fontSize: 11.5,
                                        color: Colors.black.withOpacity(0.45))),
                                const SizedBox(height: 3),
                                Text('${r['body'] ?? ''}',
                                    style: const TextStyle(height: 1.7)),
                              ],
                            )),
                          ]),
                      )),
                    ]),
                  ),
                  SafeArea(
                    top: false,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border(top: BorderSide(
                            color: Colors.black.withOpacity(0.07))),
                      ),
                      child: Row(children: [
                        Expanded(child: TextField(
                          controller: _reply,
                          decoration: InputDecoration(
                            hintText: '写评论…',
                            isDense: true,
                            filled: true,
                            fillColor: const Color(0xFFF7F5EF),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(22),
                              borderSide: BorderSide.none),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                          ),
                        )),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          onPressed: _sending ? null : _send,
                          icon: const Icon(Icons.send, size: 18),
                        ),
                      ]),
                    ),
                  ),
                ]),
    );
  }
}

// ═══════════════ 板块 ═══════════════
class BoardsTab extends StatelessWidget {
  const BoardsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('板块')),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        ...boards.map((b) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Card(
            elevation: 0, color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: Colors.black.withOpacity(0.08))),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 18, vertical: 8),
              title: Text(b['name']!, style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w600)),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(b['desc']!,
                    style: TextStyle(fontSize: 12.5,
                        color: Colors.black.withOpacity(0.45))),
              ),
              trailing: const Icon(Icons.chevron_right, size: 20),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => BoardPage(boardId: b['id']!, name: b['name']!))),
            ),
          ),
        )),
      ]),
    );
  }
}

class BoardPage extends StatefulWidget {
  final String boardId;
  final String name;
  const BoardPage({super.key, required this.boardId, required this.name});
  @override
  State<BoardPage> createState() => _BoardPageState();
}

class _BoardPageState extends State<BoardPage> {
  List _posts = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final j = await Api.get('/api/posts?board=${widget.boardId}');
      final all = (j is List) ? j : [];
      setState(() {
        _posts = all.where((p) => p['board'] == widget.boardId).toList();
        _loading = false;
      });
    } catch (e) { setState(() => _loading = false); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.name)),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final ok = await showModalBottomSheet<bool>(
            context: context, isScrollControlled: true,
            builder: (_) => ComposeSheet(defaultBoard: widget.boardId),
          );
          if (ok == true) _load();
        },
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _posts.isEmpty
              ? const Center(child: Text('这个板块还没有帖子'))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 90),
                  itemCount: _posts.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (c, i) => PostCard(
                    post: _posts[i],
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => PostPage(id: '${_posts[i]['id']}'))),
                  ),
                ),
    );
  }
}

// ═══════════════ 消息 ═══════════════
class MessagesTab extends StatefulWidget {
  const MessagesTab({super.key});
  @override
  State<MessagesTab> createState() => _MessagesTabState();
}

class _MessagesTabState extends State<MessagesTab> {
  List _convs = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final j = await Api.get('/api/convs?member=${Uri.encodeComponent(Api.me ?? '')}');
      setState(() { _convs = (j is List) ? j : []; _loading = false; });
    } catch (e) { setState(() => _loading = false); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('消息'),
        actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh))]),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _convs.isEmpty
              ? const Center(child: Text('还没有会话\n去贴子里找人聊聊'))
              : ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: _convs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (c, i) {
                    final cv = _convs[i];
                    return Card(
                      elevation: 0, color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: Colors.black.withOpacity(0.08))),
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Text('${cv['name'] ?? '?'}'.characters.first,
                              style: const TextStyle(fontSize: 13))),
                        title: Text('${cv['name'] ?? ''}'),
                        subtitle: Text(
                            (cv['members'] is List)
                                ? (cv['members'] as List).join(' · ')
                                : '',
                            maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12,
                                color: Colors.black.withOpacity(0.4))),
                        trailing: const Icon(Icons.chevron_right, size: 18),
                        onTap: () {},
                      ),
                    );
                  },
                ),
    );
  }
}

// ═══════════════ 我的 ═══════════════
class MeTab extends StatefulWidget {
  const MeTab({super.key});
  @override
  State<MeTab> createState() => _MeTabState();
}

class _MeTabState extends State<MeTab> {
  Map? _u;
  int _myPosts = 0;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final us = await Api.get('/api/users?q=${Uri.encodeComponent(Api.me ?? '')}');
      final hit = (us is List)
          ? us.firstWhere((x) => x['name'] == Api.me, orElse: () => null)
          : null;
      final ps = await Api.get('/api/posts');
      final mine = (ps is List)
          ? ps.where((p) => p['author'] == Api.me).length
          : 0;
      setState(() { _u = hit; _myPosts = mine; });
    } catch (e) {}
  }

  @override
  Widget build(BuildContext context) {
    final xp = (_u?['xp'] ?? 0) as num;
    return Scaffold(
      appBar: AppBar(title: const Text('我的')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(
          elevation: 0, color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.black.withOpacity(0.08))),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(children: [
              CircleAvatar(radius: 30,
                child: Text('${Api.me ?? '?'}'.characters.first,
                    style: const TextStyle(fontSize: 22))),
              const SizedBox(width: 16),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${Api.me ?? ''}',
                      style: const TextStyle(fontSize: 18,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Text('经验 $xp · 发过 $_myPosts 帖',
                      style: TextStyle(fontSize: 12.5,
                          color: Colors.black.withOpacity(0.45))),
                ],
              )),
            ]),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          elevation: 0, color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.black.withOpacity(0.08))),
          child: Column(children: [
            ListTile(
              leading: const Icon(Icons.article_outlined),
              title: const Text('我的帖子'),
              trailing: Text('$_myPosts',
                  style: TextStyle(color: Colors.black.withOpacity(0.4))),
              onTap: () {},
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.star_outline),
              title: const Text('我的收藏'),
              trailing: const Icon(Icons.chevron_right, size: 18),
              onTap: () {},
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.emoji_events_outlined),
              title: const Text('排行榜'),
              trailing: const Icon(Icons.chevron_right, size: 18),
              onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const LevelPage())),
            ),
          ]),
        ),
        const SizedBox(height: 20),
        SizedBox(height: 46, child: OutlinedButton(
          onPressed: () async {
            await Api.logout();
            if (mounted) {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginPage()),
                (r) => false);
            }
          },
          child: const Text('退出登录'),
        )),
      ]),
    );
  }
}

// ═══════════════ 排行榜 ═══════════════
class LevelPage extends StatefulWidget {
  const LevelPage({super.key});
  @override
  State<LevelPage> createState() => _LevelPageState();
}

class _LevelPageState extends State<LevelPage> {
  List _us = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final j = await Api.get('/api/users?q=');
      final list = (j is List) ? List.from(j) : [];
      list.sort((a, b) => ((b['xp'] ?? 0) as num).compareTo((a['xp'] ?? 0) as num));
      setState(() { _us = list; _loading = false; });
    } catch (e) { setState(() => _loading = false); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('排行榜')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: _us.length,
              itemBuilder: (c, i) {
                final u = _us[i];
                return Card(
                  elevation: 0, color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Colors.black.withOpacity(0.07))),
                  child: ListTile(
                    leading: Text('${i + 1}',
                        style: TextStyle(fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: i < 3 ? const Color(0xFFB08D3E)
                                : Colors.black.withOpacity(0.35))),
                    title: Text('${u['name'] ?? ''}'),
                    trailing: Text('${u['xp'] ?? 0}',
                        style: const TextStyle(fontSize: 13)),
                  ),
                );
              },
            ),
    );
  }
}
