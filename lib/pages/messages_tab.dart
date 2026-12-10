/// 会话列表
import 'package:flutter/material.dart';
import '../core/api.dart';
import 'friends_page.dart';
import '../core/models.dart';
import '../core/session.dart';
import '../widgets/post_card.dart';
import 'chat_page.dart';

class MessagesTab extends StatefulWidget {
  const MessagesTab({super.key});
  @override
  State<MessagesTab> createState() => _MessagesTabState();
}

class _MessagesTabState extends State<MessagesTab>
    with AutomaticKeepAliveClientMixin {
  List<Conv> _convs = const [];
  bool _loading = true;
  String? _err;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _err = null; });
    try {
      final me = SessionScope.of(context).name ?? '';
      final raw = await ApiClient.get(
          '/api/convs?member=${Uri.encodeComponent(me)}');
      setState(() { _convs = Conv.listFrom(raw); _loading = false; });
    } on ApiException catch (e) {
      setState(() { _err = e.message; _loading = false; });
    } catch (_) {
      setState(() { _err = '加载失败'; _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('消息'), actions: [
        IconButton(
          tooltip: '添加好友',
          icon: const Icon(Icons.person_add_alt, size: 20),
          onPressed: () async {
            await Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const FriendsPage()));
            _load();
          },
        ),
        IconButton(onPressed: _load, icon: const Icon(Icons.refresh, size: 20)),
      ]),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _err != null
              ? ErrorState(message: _err!, onRetry: _load)
              : _convs.isEmpty
                  ? const EmptyState(title: '还没有会话',
                      hint: '聊天功能下一批接入')
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: _convs.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (c, i) {
                        final cv = _convs[i];
                        return Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              child: Text(
                                  cv.name.isEmpty ? '?' : cv.name.characters.first,
                                  style: const TextStyle(fontSize: 13))),
                            title: Text(cv.name),
                            subtitle: Text(cv.members.join(' · '),
                                maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12,
                                    color: Colors.black.withOpacity(0.4))),
                            trailing: const Icon(Icons.chevron_right, size: 18),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => ChatPage(
                                    convId: cv.id, title: cv.name)),
                            ),
                          ),
                        );
                      },
                    ),
                    ),
    );
  }
}
