/// 本地键值存储：登录态、主题
import 'package:shared_preferences/shared_preferences.dart';

/// 本地持久化（登录态等）
class Prefs {
  static const _kToken = 'token';
  static const _kName = 'me';
  static const _kDark = 'dark';
  static const _kAccent = 'accent';
  static const _kSaveData = 'saveData';
  static const _kAdminKey = 'adminKey';

  static Future<Map<String, String?>> load() async {
    final sp = await SharedPreferences.getInstance();
    return {'token': sp.getString(_kToken), 'name': sp.getString(_kName),
            'dark': sp.getString(_kDark), 'accent': sp.getString(_kAccent), 'saveData': sp.getString(_kSaveData),
            'adminKey': sp.getString(_kAdminKey)};
  }

  static Future<void> save(String token, String name) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_kToken, token);
    await sp.setString(_kName, name);
  }

  static Future<void> setDark(bool v) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_kDark, v ? '1' : '0');
  }

  static Future<void> setAccent(String v) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_kAccent, v);
  }

  static Future<void> setSaveData(bool v) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_kSaveData, v ? '1' : '0');
  }

  static Future<void> setAdminKey(String v) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_kAdminKey, v);
  }

  static Future<void> clear() async {
    final sp = await SharedPreferences.getInstance();
    await sp.remove(_kToken);
    await sp.remove(_kName);
  }
}
