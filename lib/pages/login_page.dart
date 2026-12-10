import 'package:flutter/material.dart';
import '../core/session.dart';
import '../core/theme.dart';
import 'root_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _user = TextEditingController();
  final _pw = TextEditingController();
  final _phone = TextEditingController();
  bool _reg = false, _busy = false;
  String? _err;

  @override
  void dispose() {
    _user.dispose(); _pw.dispose(); _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final u = _user.text.trim();
    final p = _pw.text;
    if (u.length < 2) { setState(() => _err = '用户名至少 2 个字'); return; }
    if (p.length < 6) { setState(() => _err = '密码至少 6 位'); return; }
    if (_reg && !RegExp(r'^\d{11}$').hasMatch(_phone.text.trim())) {
      setState(() => _err = '请填写 11 位手机号');
      return;
    }
    setState(() { _busy = true; _err = null; });
    final err = await SessionScope.of(context)
        .login(u, p, register: _reg, phone: _phone.text.trim());
    if (!mounted) return;
    setState(() => _busy = false);
    if (err == null) {
      Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const RootPage()));
    } else {
      setState(() => _err = err);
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
                  style: TextStyle(fontSize: 40, letterSpacing: 10,
                      color: AppColor.ink)),
              const SizedBox(height: 8),
              Text('TIANSHU FORUM',
                  style: TextStyle(fontSize: 11, letterSpacing: 5,
                      color: Colors.black.withOpacity(0.42))),
              const SizedBox(height: 40),
              TextField(controller: _user,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                      labelText: '用户名', prefixIcon: Icon(Icons.person_outline))),
              const SizedBox(height: 14),
              TextField(controller: _pw, obscureText: true,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(
                      labelText: '密码', prefixIcon: Icon(Icons.lock_outline))),
              if (_reg) ...[
                const SizedBox(height: 14),
                TextField(controller: _phone, maxLength: 11,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                        labelText: '手机号（一证一号）',
                        prefixIcon: Icon(Icons.smartphone))),
              ],
              if (_err != null) ...[
                const SizedBox(height: 10),
                Align(alignment: Alignment.centerLeft,
                  child: Text(_err!, style: const TextStyle(
                      color: Colors.redAccent, fontSize: 13))),
              ],
              const SizedBox(height: 22),
              SizedBox(width: double.infinity, height: 50,
                child: FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: _busy
                      ? const SizedBox(width: 18, height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2,
                              color: Colors.white))
                      : Text(_reg ? '注册并登录' : '登录',
                          style: const TextStyle(fontSize: 15)),
                )),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () => setState(() { _reg = !_reg; _err = null; }),
                child: Text(_reg ? '已有账号，去登录' : '没有账号，去注册',
                    style: const TextStyle(fontSize: 13)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
