/// 草稿箱：支持多份草稿（本地存储，不上传）
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class Draft {
  final String id;
  final String board;
  final String title;
  final String body;
  final int ts;

  Draft({required this.id, required this.board, required this.title,
      required this.body, required this.ts});

  Map<String, dynamic> toJson() =>
      {'id': id, 'board': board, 'title': title, 'body': body, 'ts': ts};

  factory Draft.fromJson(Map<String, dynamic> j) => Draft(
        id: '${j['id'] ?? ''}',
        board: '${j['board'] ?? 'general'}',
        title: '${j['title'] ?? ''}',
        body: '${j['body'] ?? ''}',
        ts: (j['ts'] is num) ? (j['ts'] as num).toInt() : 0,
      );
}

class Drafts {
  static const _key = 'drafts_v2';

  static Future<List<Draft>> list() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final raw = sp.getString(_key);
      if (raw == null || raw.isEmpty) return [];
      final arr = jsonDecode(raw);
      if (arr is! List) return [];
      final out = arr
          .whereType<Map>()
          .map((e) => Draft.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      out.sort((a, b) => b.ts.compareTo(a.ts));
      return out;
    } catch (_) {
      return [];
    }
  }

  static Future<void> save(Draft d) async {
    final all = await list();
    all.removeWhere((x) => x.id == d.id);
    all.insert(0, d);
    await _write(all.take(30).toList());
  }

  static Future<void> remove(String id) async {
    final all = await list();
    all.removeWhere((x) => x.id == id);
    await _write(all);
  }

  static Future<void> clear() async {
    final sp = await SharedPreferences.getInstance();
    await sp.remove(_key);
  }

  static Future<void> _write(List<Draft> all) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(
        _key, jsonEncode(all.map((e) => e.toJson()).toList()));
  }
}
