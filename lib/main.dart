/// 应用入口：会话恢复、主题、全局背景、启动页
import 'dart:async';
import 'package:flutter/material.dart';
import 'core/session.dart';
import 'core/api.dart';
import 'core/theme.dart';
import 'pages/login_page.dart';
import 'pages/root_page.dart';
import 'pages/splash_page.dart';
import 'widgets/glass.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final session = Session();
  await session.restore();
  session.connectNetwork();
  runApp(TianshuApp(session: session));
}

class TianshuApp extends StatelessWidget {
  final Session session;
  const TianshuApp({super.key, required this.session});

  @override
  Widget build(BuildContext context) {
    return SessionScope(
      session: session,
      child: AnimatedBuilder(
        animation: session,
        builder: (_, __) => MaterialApp(
          title: '天枢论坛',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(session.accent),
          darkTheme: buildDarkTheme(),
          themeMode: session.dark ? ThemeMode.dark : ThemeMode.light,
          // 全局静态渐变背景：所有页面共用一层
          builder: (ctx, child) => MeshWavesBackground(
            dark: Theme.of(ctx).brightness == Brightness.dark,
            accent: session.accent,
            child: child ?? const SizedBox.shrink(),
          ),
          home: _Boot(session: session),
        ),
      ),
    );
  }
}

class _Boot extends StatefulWidget {
  final Session session;
  const _Boot({required this.session});
  @override
  State<_Boot> createState() => _BootState();
}

class _BootState extends State<_Boot> {
  bool _splash = true;

  @override
  void initState() {
    super.initState();
    // 开屏期间预热数据，减少进入首页后的等待
    WidgetsBinding.instance.addPostFrameCallback((_) => _prefetch());
    // 硬兜底：4 秒后无论如何进入主内容
    Timer(const Duration(seconds: 4), () {
      if (mounted && _splash) setState(() => _splash = false);
    });
  }

  Future<void> _prefetch() async {
    if (!widget.session.loggedIn) return;
    try {
      await Future.wait([
        ApiClient.get('/api/posts'),
        ApiClient.get('/api/convs'),
      ]);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    if (_splash) {
      return SplashPage(onDone: () {
        if (mounted) setState(() => _splash = false);
      });
    }
    return AnimatedBuilder(
      animation: widget.session,
      builder: (_, __) {
        // 会话未就绪时给个过渡，避免出现"只有背景"的空屏
        if (!widget.session.ready) {
          return const Center(
              child: CircularProgressIndicator(strokeWidth: 2));
        }
        return widget.session.loggedIn
            ? const RootPage()
            : const LoginPage();
      },
    );
  }
}
