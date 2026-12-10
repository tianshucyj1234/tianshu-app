/// 底部五栏框架
import 'package:flutter/material.dart';
import 'boards_tab.dart';
import 'home_tab.dart';
import 'me_tab.dart';
import 'agent_page.dart';
import '../widgets/glass.dart';
import 'messages_tab.dart';

class RootPage extends StatefulWidget {
  const RootPage({super.key});
  @override
  State<RootPage> createState() => _RootPageState();
}

class _RootPageState extends State<RootPage> {
  int _index = 0;

  final List<Widget> _pages = const [
    HomeTab(), BoardsTab(), MessagesTab(), AgentPage(), MeTab(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: MeshWavesBackground(
        child: IndexedStack(index: _index, children: _pages),
      ),
      bottomNavigationBar: GlassNavBar(
        index: _index,
        onSelect: (i) => setState(() => _index = i),
      ),
    );
  }
}
