/// 聊天：本地存储 + 服务端中转（HTTP），轮询去重
import 'dart:async';
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/local_db.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';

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
  List<Map<String, Object?>> _msgs = const [];
  Timer? _poll;
  String _me = '';
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final n = SessionScope.of(context).name;
      if (n == null || n.isEmpty) {
        if (mounted) Navigator.of(context).maybePop();
        return;
      }
      _me = n;
      await _loadLocal();
      _startPolling();
      _markRead();
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _markRead() {
    ApiClient.post('/api/chat/read', {'conv': widget.convId, 'user': _me})
        .catchError((_) => {});
  }

  Future<void> _loadLocal() async {
    final rows = await LocalDb.messages(widget.convId);
    if (!mounted) return;
    setState(() => _msgs = rows);
    _toBottom();
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });
  }

  /// 每 3 秒拉一次服务端消息，按 id 去重后并入本地
  void _startPolling() {
    _poll?.cancel();
    _poll = Timer.periodic(const Duration(seconds: 3), (_) async {
      if (!mounted) return;
      try {
        final remote = await ApiClient.get(
            '/api/chat/${Uri.encodeComponent(widget.convId)}');
        if (remote is! List) return;
        var changed = false;
        for (final raw in remote) {
          final m = raw as Map;
          final id = '${m['id'] ?? ''}';
          if (id.isEmpty) continue;
          if (_msgs.any((x) => '${x['id']}' == id)) continue;
          await LocalDb.putMessage(
            id: id,
            conv: widget.convId,
            sender: '${m['sender'] ?? '?'}',
            body: '${m['body'] ?? ''}',
            ts: (m['ts'] is num) ? (m['ts'] as num).toInt() : null,
            state: 0,
          );
          changed = true;
        }
        if (changed) await _loadLocal();
        _markRead();   // 每轮都标一次，确保未读清零
      } catch (_) {}
    });
  }

  Future<void> _send() async {
    final txt = _input.text.trim();
    if (txt.isEmpty || _sending) return;
    setState(() => _sending = true);
    _input.clear();

    await LocalDb.putMessage(
        conv: widget.convId, sender: _me, body: txt, state: 1);
    await _loadLocal();

    try {
      await ApiClient.post('/api/chat', {
        'conv': widget.convId,
        'user': _me,
        'body': txt,
      });
      if (_msgs.isNotEmpty) {
        await LocalDb.markSent('${_msgs.last['id']}');
      }
      _markRead();   // 自己发完也算已读，避免自己消息计未读
    } catch (_) {
      // 留在本地队列，网络恢复后补发
    }
    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(widget.title)),
      body: Column(children: [
        Expanded(
          child: _msgs.isEmpty
              ? const Center(
                  child: Text('还没有消息，打个招呼吧',
                      style: TextStyle(fontSize: 13, color: Color(0x66000000))))
              : ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
                  itemCount: _msgs.length,
                  itemBuilder: (c, i) {
                    final m = _msgs[i];
                    final mine = '${m['sender']}' == _me;
                    final pending = (m['state'] as int? ?? 0) == 1;
                    return Align(
                      alignment:
                          mine ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        constraints: BoxConstraints(
                            maxWidth:
                                MediaQuery.of(context).size.width * 0.74),
                        child: GlassBubble(
                          text: '${m['body'] ?? ''}'
                              '${pending ? '  ·  待发送' : ''}',
                          mine: mine,
                        ),
                      ),
                    );
                  },
                ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(12, 8, 12,
              8 + MediaQuery.of(context).padding.bottom),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(.72),
            border: Border(
                top: BorderSide(color: Colors.white.withOpacity(.9))),
          ),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: _input,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                style: const TextStyle(fontSize: 14),
                decoration: const InputDecoration(
                  hintText: '说点什么…',
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 42,
              child: FilledButton(
                onPressed: _sending ? null : _send,
                style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 42),
                    padding: const EdgeInsets.symmetric(horizontal: 18)),
                child: const Text('发送', style: TextStyle(fontSize: 13)),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}
