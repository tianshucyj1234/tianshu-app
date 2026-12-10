import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../core/api.dart';
import '../core/local_db.dart';
import '../core/theme.dart';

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
  StreamSubscription? _sub;
  bool _connected = false;
  String _me = '';

  @override
  void initState() {
    super.initState();
    _boot();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _ch?.sink.close();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _boot() async {
    _me = ApiClient.token == null ? '我' : (await _whoAmI());
    await _loadLocal();
    _connect();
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
    await LocalDb.putMessage(
        conv: widget.convId, sender: _me, body: txt);
    await _loadLocal();
    try {
      _ch?.sink.add(jsonEncode({'body': txt}));
    } catch (_) {}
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
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.72),
                        decoration: BoxDecoration(
                          color: mine ? AppColor.ink : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: mine ? null
                              : Border.all(color: AppColor.line),
                        ),
                        child: Text('${m['body']}',
                            style: TextStyle(fontSize: 14.5, height: 1.6,
                                color: mine ? Colors.white : Colors.black87)),
                      ),
                    );
                  },
                ),
        ),
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: AppColor.line)),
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
