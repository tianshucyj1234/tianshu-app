/// 底部五栏框架
import 'package:flutter/material.dart';
import 'boards_tab.dart';
import 'home_tab.dart';
import 'me_tab.dart';
import 'agent_page.dart';
import '../core/session.dart';
import 'dart:async';
import '../core/api.dart';
import '../widgets/glass.dart';
import '../widgets/side_drawer.dart';
import 'messages_tab.dart';

class RootPage extends StatefulWidget {
  const RootPage({super.key});
  @override
  State<RootPage> createState() => _RootPageState();
}

/// 全局 Scaffold key：让任意子页面都能打开根侧边栏
final GlobalKey<ScaffoldState> rootScaffoldKey = GlobalKey<ScaffoldState>();

class _RootPageState extends State<RootPage> {
  int _index = 0;
  int _unread = 0;
  Timer? _pollTimer;
  Timer? _pingTimer;

  final List<Widget> _pages = const [
    HomeTab(), BoardsTab(), MessagesTab(), AgentPage(), MeTab(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadUnread());
    // 每 25 秒刷新一次未读（开销很小，一个 COUNT 查询）
    _pollTimer = Timer.periodic(const Duration(seconds: 25), (_) {
      if (mounted) _loadUnread();
    });
    // 在线心跳：每 60 秒上报一次
    _ping();
    _pingTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      if (mounted) _ping();
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _pingTimer?.cancel();
    super.dispose();
  }

  Future<void> _ping() async {
    try {
      final me = SessionScope.of(context).name;
      if (me == null || me.isEmpty) return;
      await ApiClient.post('/api/ping', {'name': me});
    } catch (_) {}
  }

  Future<void> _loadUnread() async {
    try {
      final me = SessionScope.of(context).name;
      if (me == null || me.isEmpty) return;
      final j = await ApiClient.get(
          '/api/convs?member=${Uri.encodeComponent(me)}');
      if (!mounted) return;
      var n = 0;
      if (j is List) {
        for (final c in j) {
          final v = (c as Map)['unread'];
          if (v is num) n += v.toInt();
        }
      }
      setState(() => _unread = n);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: rootScaffoldKey,
      backgroundColor: Colors.transparent,
      drawer: const SideDrawer(),
      drawerEnableOpenDragGesture: true,
      body: Column(children: [
        OfflineBanner(),
        Expanded(
          child: IndexedStack(
            key: const ValueKey('root-stack'),
            index: _index,
            children: List.generate(_pages.length, (i) {
              // 非当前页停止动画/重绘，切换更顺滑
              return TickerMode(
                enabled: i == _index,
                child: RepaintBoundary(child: _pages[i]),
              );
            }),
          ),
        ),
      ]),
      bottomNavigationBar: GlassNavBar(
        index: _index,
        badges: {2: _unread},
        onSelect: (i) {
          setState(() => _index = i);
          if (i == 2) _loadUnread();
        },
      ),
    );
  }
}


/// 无网时的顶部提示条
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final net = SessionScope.of(context).net;
    return AnimatedBuilder(
      animation: net,
      builder: (c, _) {
        if (net.online) return const SizedBox.shrink();
        return Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(16,
              MediaQuery.of(context).padding.top + 6, 16, 8),
          color: const Color(0xFFFFF4E5),
          child: const Row(children: [
            Icon(Icons.wifi_off, size: 15, color: Color(0xFFB26A00)),
            SizedBox(width: 8),
            Expanded(child: Text('当前没有网络，恢复后会自动补发未发送的内容',
                style: TextStyle(fontSize: 11.5, color: Color(0xFFB26A00)))),
          ]),
        );
      },
    );
  }
}
