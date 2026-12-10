import 'package:shared_preferences/shared_preferences.dart';

/// 本地持久化（登录态等）
class Prefs {
  static const _kToken = 'token';
  static const _kName = 'me';

  static Future<Map<String, String?>> load() async {
    final sp = await SharedPreferences.getInstance();
    return {'token': sp.getString(_kToken), 'name': sp.getString(_kName)};
  }

  static Future<void> save(String token, String name) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_kToken, token);
    await sp.setString(_kName, name);
  }

  static Future<void> clear() async {
    final sp = await SharedPreferences.getInstance();
    await sp.remove(_kToken);
    await sp.remove(_kName);
  }
}
