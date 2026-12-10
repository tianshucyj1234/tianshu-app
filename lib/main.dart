import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

// ───────────────── 接口层 ─────────────────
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
    final r = await http.post(Uri.parse('$base$p'), headers: _h, body: jsonEncode(b))
        .timeout(const Duration(seconds: 15));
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

// ───────────────── 入口 ─────────────────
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
      ),
      home: Api.token == null ? const LoginPage() : const HomePage(),
    );
  }
}

// ───────────────── 登录 ─────────────────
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
          MaterialPageRoute(builder: (_) => const HomePage()));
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

// ───────────────── 首页 ─────────────────
class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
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
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
          IconButton(icon: const Icon(Icons.logout), onPressed: () async {
            await Api.logout();
            if (mounted) {
              Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const LoginPage()));
            }
          }),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _err != null
              ? Center(child: Text(_err!))
              : _posts.isEmpty
                  ? const Center(child: Text('还没有帖子'))
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(14),
                        itemCount: _posts.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (c, i) {
                          final p = _posts[i];
                          return Card(
                            elevation: 0,
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(color: Colors.black.withOpacity(0.08)),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                    builder: (_) => PostPage(id: '${p['id']}')),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('${p['title'] ?? ''}',
                                        style: const TextStyle(fontSize: 16,
                                            fontWeight: FontWeight.w600)),
                                    const SizedBox(height: 8),
                                    Text('${p['body'] ?? ''}', maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(height: 1.7,
                                            color: Colors.black.withOpacity(0.55))),
                                    const SizedBox(height: 10),
                                    Text('${p['author'] ?? ''} · ${p['replies'] ?? 0} 评论',
                                        style: TextStyle(fontSize: 12,
                                            color: Colors.black.withOpacity(0.4))),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}

// ───────────────── 帖子详情 ─────────────────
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('帖子')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _p == null
              ? const Center(child: Text('帖子不存在'))
              : ListView(padding: const EdgeInsets.all(18), children: [
                  Text('${_p!['title'] ?? ''}',
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  Text('${_p!['author'] ?? ''}',
                      style: TextStyle(fontSize: 12,
                          color: Colors.black.withOpacity(0.45))),
                  const SizedBox(height: 18),
                  Text('${_p!['body'] ?? ''}',
                      style: const TextStyle(fontSize: 15, height: 1.9)),
                  const Divider(height: 40),
                  Text('${_rs.length} 条评论',
                      style: TextStyle(fontSize: 13,
                          color: Colors.black.withOpacity(0.4))),
                  const SizedBox(height: 10),
                  ..._rs.map((r) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          CircleAvatar(radius: 13,
                              child: Text('${r['author'] ?? '?'}'.substring(0, 1),
                                  style: const TextStyle(fontSize: 10))),
                          const SizedBox(width: 10),
                          Expanded(child: Text('${r['body'] ?? ''}',
                              style: const TextStyle(height: 1.7))),
                        ]),
                      )),
                ]),
    );
  }
}
