/// 全局会话：登录、登出、主题切换
import 'package:flutter/widgets.dart';
import 'api.dart';
import 'prefs.dart';
import 'network.dart';
import 'local_db.dart';

/// 全局会话状态（轻量响应式，不引入第三方状态库）
class Session extends ChangeNotifier {
  String? _token;
  String? _name;
  bool _ready = false;
  bool _dark = false;
  String _accent = 'cyan';
  bool _saveData = true;
  String _adminKey = '';
  final net = NetStatus();

  String? get token => _token;
  String? get name => _name;
  bool get ready => _ready;
  bool get dark => _dark;
  String get accent => _accent;
  bool get saveData => _saveData;
  String get adminKey => _adminKey;
  bool get isAdmin => _adminKey.isNotEmpty;
  bool get loggedIn => _token != null && _token!.isNotEmpty;

  Session() {
    ApiClient.onUnauthorized = () {
      signOut();
    };
  }

  Future<void> connectNetwork() async {
    await net.start();
    // 从无网恢复：把待发消息补发出去
    net.onReconnect(() {
      try { flushOutbox(); } catch (_) {}
    });
  }

  Future<void> restore() async {
    final p = await Prefs.load();
    _token = p['token'];
    _name = p['name'];
    ApiClient.token = _token;
    _dark = (p['dark'] == '1');
    _accent = p['accent'] ?? 'cyan';
    _saveData = (p['saveData'] ?? '1') == '1';
    _adminKey = (p['adminKey'] ?? '').trim();
    _ready = true;
    notifyListeners();
  }

  Future<void> setAccent(String v) async {
    _accent = v;
    await Prefs.setAccent(v);
    notifyListeners();
  }

  /// 补发离线期间排队的消息
  Future<void> flushOutbox() async {
    List<Map<String, Object?>> pending;
    try {
      pending = await LocalDb.pendingMessages();
    } catch (_) {
      return;
    }
    for (final m in pending) {
      try {
        await ApiClient.post('/api/chat', {
          'conv': '${m['conv']}',
          'user': '${m['sender']}',
          'body': '${m['body']}',
        });
        await LocalDb.markSent('${m['id']}');
      } catch (_) {
        break;
      }
    }
  }

  Future<void> setAdminKey(String v) async {
    _adminKey = v.trim();
    await Prefs.setAdminKey(v);
    notifyListeners();
  }

  Future<void> toggleSaveData() async {
    _saveData = !_saveData;
    await Prefs.setSaveData(_saveData);
    notifyListeners();
  }

  Future<void> toggleDark() async {
    _dark = !_dark;
    await Prefs.setDark(_dark);
    notifyListeners();
  }

  Future<void> signIn(String token, String name) async {
    _token = token;
    _name = name;
    ApiClient.token = token;
    await Prefs.save(token, name);
    notifyListeners();
  }

  Future<void> signOut() async {
    _token = null;
    _name = null;
    ApiClient.token = null;
    await Prefs.clear();
    notifyListeners();
  }

  /// 用账号密码登录 / 注册
  Future<String?> login(String user, String pw, {bool register = false,
      String phone = '', String invite = ''}) async {
    try {
      final j = await ApiClient.post(
        register ? '/api/auth/register?invite=${Uri.encodeComponent(invite)}'
                 : '/api/auth/login',
        {'name': user, 'pw': pw, if (register) 'phone': phone},
      );
      if (j is Map && j['token'] != null) {
        await signIn('${j['token']}', '${j['name'] ?? user}');
        return null;
      }
      return '登录失败';
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return '网络错误';
    }
  }
}

/// 通过 InheritedWidget 暴露给子组件
class SessionScope extends InheritedNotifier<Session> {
  const SessionScope({super.key, required Session session, required super.child})
      : super(notifier: session);

  static Session of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SessionScope>();
    assert(scope != null, 'SessionScope 未挂载');
    return scope!.notifier!;
  }
}
