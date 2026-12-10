/// 登录 / 注册
import 'package:flutter/material.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _user = TextEditingController();
  final _pw = TextEditingController();
  final _phone = TextEditingController();
  final _invite = TextEditingController();
  bool _reg = false, _busy = false;
  String? _err;

  @override
  void dispose() {
    _user.dispose(); _pw.dispose(); _phone.dispose(); _invite.dispose();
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
        .login(u, p, register: _reg, phone: _phone.text.trim(),
            invite: _invite.text.trim());
    if (!mounted) return;
    setState(() => _busy = false);
    // 登录成功由上层（_Boot）根据会话状态自动切到主界面，
    // 这里不要再手动 push，否则会和自动切换打架 → 卡在背景
    if (err != null) {
      setState(() => _err = err);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          // 背景光晕（极淡，只做层次）
          Positioned(
            top: -60, left: 0, right: 0,
            child: Center(
              child: Container(
                width: 280, height: 280,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [
                    Color(0x337FA9AD), Color(0x00000000),
                  ]),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 26),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('天枢论坛', style: TextStyle(
                        fontSize: 32, letterSpacing: 10,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF22383A))),
                    const SizedBox(height: 8),
                    Text('TIANSHU FORUM', style: TextStyle(
                        fontSize: 10, letterSpacing: 5,
                        color: const Color(0xFF22383A).withOpacity(.42))),
                    const SizedBox(height: 34),
                    GlassCard(
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                      radius: 20,
                      blur: 22,
                      child: Column(children: [
                        TextField(
                          controller: _user,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                              labelText: '用户名',
                              prefixIcon: Icon(Icons.person_outline, size: 19)),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _pw,
                          obscureText: true,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _submit(),
                          decoration: const InputDecoration(
                              labelText: '密码',
                              prefixIcon: Icon(Icons.lock_outline, size: 19)),
                        ),
                        if (_reg) ...[
                          const SizedBox(height: 14),
                          TextField(
                            controller: _invite,
                            decoration: const InputDecoration(
                                labelText: '邀请码',
                                hintText: '北斗引航',
                                prefixIcon: Icon(Icons.vpn_key_outlined, size: 19)),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _phone,
                            maxLength: 11,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                                labelText: '手机号（一证一号）',
                                prefixIcon: Icon(Icons.smartphone, size: 19)),
                          ),
                        ],
                        if (_err != null) ...[
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(_err!, style: const TextStyle(
                                color: AppColor.danger, fontSize: 12.5)),
                          ),
                        ],
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity, height: 48,
                          child: FilledButton(
                            onPressed: _busy ? null : _submit,
                            child: _busy
                                ? const SizedBox(width: 18, height: 18,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2, color: Colors.white))
                                : Text(_reg ? '注册并登录' : '登录',
                                    style: const TextStyle(fontSize: 15,
                                        letterSpacing: 2)),
                          ),
                        ),
                        const SizedBox(height: 4),
                        TextButton(
                          onPressed: () => setState(() {
                            _reg = !_reg; _err = null;
                          }),
                          child: Text(_reg ? '已有账号，去登录' : '没有账号，去注册',
                              style: const TextStyle(fontSize: 12.5)),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 26),
                    Text('北斗七阶 · 私人社区', style: TextStyle(
                        fontSize: 10.5, letterSpacing: 2,
                        color: const Color(0xFF22383A).withOpacity(.3))),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
