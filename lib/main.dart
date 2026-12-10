import 'package:flutter/material.dart';
import 'core/session.dart';
import 'core/theme.dart';
import 'pages/login_page.dart';
import 'pages/root_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final session = Session();
  await session.restore();
  runApp(TianshuApp(session: session));
}

class TianshuApp extends StatelessWidget {
  final Session session;
  const TianshuApp({super.key, required this.session});

  @override
  Widget build(BuildContext context) {
    return SessionScope(
      session: session,
      child: MaterialApp(
        title: '天枢论坛',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: AnimatedBuilder(
          animation: session,
          builder: (_, __) =>
              session.loggedIn ? const RootPage() : const LoginPage(),
        ),
      ),
    );
  }
}
