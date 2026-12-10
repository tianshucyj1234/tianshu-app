/// 聊天（本地存储 + WebSocket）
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../core/api.dart';
import '../core/local_db.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';

/// 聊天：消息全部存本地 SQLite，服务器只做中转
class ChatPage extends StatefulWidget {
  final String convId;
  final String title;
  const ChatPage({super.key, required this.convId, required this.title});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  List<Map<String, Object?>> _msgs = [];
  WebSocketChannel? _ch;
  Timer? _pollTimer;
  StreamSubscription? _sub;
  bool _connected = false;
  String _me = '';

  @override
  void initState() {
    super.initState();
    _boot();
  }

  /// WS 没连上时，用轮询兜底，保证「实时」
  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
      if (!mounted) return;
      try {
        final remote = await ApiClient.get(
            '/api/chat?conv=${Uri.encodeComponent(widget.convId)}');
        if (remote is List && remote.length != _msgs.length) {
          await _loadLocal();
    // 打开会话即标记已读（服务端记时间戳）
    ApiClient.post('/api/chat/read',
        {'conv': widget.convId, 'user': _me}).catchError((_) => {});
        }
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _sub?.cancel();
    _ch?.sink.close();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _boot() async {
    _me = ApiClient.token == null ? '我' : (await _whoAmI());
    await _loadLocal();
    // 打开会话即标记已读（服务端记时间戳）
    ApiClient.post('/api/chat/read',
        {'conv': widget.convId, 'user': _me}).catchError((_) => {});
    _connect();
    // 无论 WS 是否成功，都开轮询兜底（WS 通时也不影响，只是多一次轻查询）
    _startPolling();
  }

  Future<String> _whoAmI() async {
    try {
      final j = await ApiClient.get('/api/me');
      if (j is Map && j['name'] != null) return '${j['name']}';
    } catch (_) {}
    return '我';
  }

  Future<void> _loadLocal() async {
    final rows = await LocalDb.messages(widget.convId);
    if (!mounted) return;
    setState(() => _msgs = rows);
    _toBottom();
  }

  void _connect() {
    final wsBase = ApiClient.base.replaceFirst('https://', 'wss://')
        .replaceFirst('http://', 'ws://');
    final uri = Uri.parse(
        '$wsBase/ws/${Uri.encodeComponent(widget.convId)}?name=${Uri.encodeComponent(_me)}');
    try {
      final ch = WebSocketChannel.connect(uri);
      _ch = ch;
      _sub = ch.stream.listen((raw) {
        try {
          final j = jsonDecode(raw is String ? raw : utf8.decode(raw));
          final sender = '${j['sender'] ?? ''}';
          final body = '${j['body'] ?? ''}';
          final ts = (j['ts'] is num) ? (j['ts'] as num).toInt()
              : DateTime.now().millisecondsSinceEpoch;
          if (body.isEmpty) return;
          LocalDb.putMessage(conv: widget.convId, sender: sender, body: body, ts: ts);
          _loadLocal();
        } catch (_) {}
      }, onDone: () {
        if (mounted) setState(() => _connected = false);
      }, onError: (_) {
        if (mounted) setState(() => _connected = false);
      });
      setState(() => _connected = true);
    } catch (_) {
      setState(() => _connected = false);
    }
  }

  Future<void> _send() async {
    final txt = _input.text.trim();
    if (txt.isEmpty) return;
    _input.clear();
    // 先入队（state=1 表示待发），再尝试发送
    await LocalDb.putMessage(
        conv: widget.convId, sender: _me, body: txt, state: 1);
    await _loadLocal();
    // 打开会话即标记已读（服务端记时间戳）
    ApiClient.post('/api/chat/read',
        {'conv': widget.convId, 'user': _me}).catchError((_) => {});
    try {
      _ch?.sink.add(jsonEncode({'body': txt}));
      await LocalDb.markSent(
          '${widget.convId}_${_me}_${_msgs.isEmpty ? DateTime.now().millisecondsSinceEpoch : _msgs.last['ts']}');
    } catch (_) {
      // 没连上，留在队列里，等网络恢复由 flushOutbox 补发
    }
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(child: Container(
              width: 8, height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _connected ? const Color(0xFF2E7D4F) : Colors.grey,
              ),
            )),
          ),
        ],
      ),
      body: Column(children: [
        Expanded(
          child: _msgs.isEmpty
              ? Center(child: Text('还没有消息',
                  style: TextStyle(fontSize: 13,
                      color: Colors.black.withOpacity(0.35))))
              : ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.all(14),
                  itemCount: _msgs.length,
                  itemBuilder: (c, i) {
                    final m = _msgs[i];
                    final mine = '${m['sender']}' == _me;
                    return Align(
                      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.74),
                        child: GlassBubble(text: '${m['body']}', mine: mine),
                      ),
                    );
                  },
                ),
        ),
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.55),
              border: Border(
                  top: BorderSide(color: Colors.white.withOpacity(.7))),
            ),
            child: Row(children: [
              Expanded(child: TextField(
                controller: _input,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                decoration: InputDecoration(
                  hintText: '说点什么…',
                  isDense: true,
                  fillColor: AppColor.paper,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: BorderSide.none),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: BorderSide.none),
                ),
              )),
              const SizedBox(width: 8),
              IconButton.filled(onPressed: _send,
                  icon: const Icon(Icons.send_rounded, size: 18)),
            ]),
          ),
        ),
      ]),
    );
  }
}
