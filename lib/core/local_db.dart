/// 本地 SQLite：消息 / 记忆 / 插件 / 任务
import 'dart:async';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// 本地数据库：聊天记录、AI 记忆、插件、Agent 任务全部存这里
/// 服务器只负责账号与消息转发，不做历史存储。
class LocalDb {
  static Database? _db;

  static Future<Database> get db async {
    if (_db != null) return _db!;
    final dir = await getDatabasesPath();
    _db = await openDatabase(
      p.join(dir, 'tianshu.db'),
      version: 1,
      onCreate: (d, v) async {
        await d.execute('''
          CREATE TABLE messages(
            id TEXT PRIMARY KEY,
            conv TEXT NOT NULL,
            sender TEXT NOT NULL,
            body TEXT NOT NULL,
            ts INTEGER NOT NULL,
            state INTEGER DEFAULT 0   -- 0 已发 1 待发
          )''');
        await d.execute('CREATE INDEX idx_msg_conv ON messages(conv, ts)');
        await d.execute('''
          CREATE TABLE convs(
            id TEXT PRIMARY KEY,
            name TEXT,
            members TEXT,
            updated INTEGER
          )''');
        await d.execute('''
          CREATE TABLE memories(
            id TEXT PRIMARY KEY,
            scope TEXT,
            conv TEXT,
            kind TEXT,
            content TEXT,
            weight INTEGER DEFAULT 1,
            updated INTEGER
          )''');
        await d.execute('''
          CREATE TABLE plugins(
            id TEXT PRIMARY KEY,
            name TEXT,
            kind TEXT,
            config TEXT,
            enabled INTEGER DEFAULT 1,
            updated INTEGER
          )''');
        await d.execute('''
          CREATE TABLE tasks(
            id TEXT PRIMARY KEY,
            title TEXT,
            status TEXT,
            result TEXT,
            updated INTEGER
          )''');
      },
    );
    return _db!;
  }

  // ── 消息 ──
  static Future<void> putMessage({
    String? id,
    required String conv, required String sender,
    required String body, int? ts, int state = 0,
  }) async {
    final d = await db;
    final t = ts ?? DateTime.now().millisecondsSinceEpoch;
    await d.insert('messages', {
      'id': id ?? '${conv}_${sender}_$t',
      'conv': conv, 'sender': sender, 'body': body, 'ts': t, 'state': state,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    await d.insert('convs', {
      'id': conv, 'updated': t,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    await d.update('convs', {'updated': t},
        where: 'id = ?', whereArgs: [conv]);
  }

  static Future<List<Map<String, Object?>>> messages(String conv,
      {int limit = 200}) async {
    final d = await db;
    return d.query('messages', where: 'conv = ?', whereArgs: [conv],
        orderBy: 'ts ASC', limit: limit);
  }

  /// 取待发消息（离线时排队的）
  static Future<List<Map<String, Object?>>> pendingMessages() async {
    final d = await db;
    return d.query('messages', where: 'state = 1', orderBy: 'ts ASC', limit: 200);
  }

  static Future<void> markSent(String id) async {
    final d = await db;
    await d.update('messages', {'state': 0}, where: 'id = ?', whereArgs: [id]);
  }

  static Future<List<Map<String, Object?>>> convList() async {
    final d = await db;
    return d.rawQuery('''
      SELECT c.id, c.name, c.members, c.updated,
        (SELECT body FROM messages m WHERE m.conv=c.id ORDER BY ts DESC LIMIT 1) last_body,
        (SELECT COUNT(*) FROM messages m WHERE m.conv=c.id) total
      FROM convs c ORDER BY c.updated DESC''');
  }

  // ── 记忆 ──
  static Future<void> addMemory(String content,
      {String scope = 'global', String conv = '', String kind = 'fact'}) async {
    final d = await db;
    final t = DateTime.now().millisecondsSinceEpoch;
    await d.insert('memories', {
      'id': 'mem_$t', 'scope': scope, 'conv': conv, 'kind': kind,
      'content': content, 'weight': 1, 'updated': t,
    });
  }

  static Future<List<Map<String, Object?>>> memories({String? conv}) async {
    final d = await db;
    if (conv == null || conv.isEmpty) {
      return d.query('memories', orderBy: 'updated DESC', limit: 200);
    }
    return d.query('memories',
        where: 'conv = ? OR scope = ?', whereArgs: [conv, 'global'],
        orderBy: 'updated DESC', limit: 200);
  }

  // ── 插件 ──
  static Future<List<Map<String, Object?>>> plugins() async {
    final d = await db;
    return d.query('plugins', orderBy: 'updated DESC');
  }

  static Future<void> addPlugin(String name, String kind, String config) async {
    final d = await db;
    final t = DateTime.now().millisecondsSinceEpoch;
    await d.insert('plugins', {
      'id': 'pl_$t', 'name': name, 'kind': kind, 'config': config,
      'enabled': 1, 'updated': t,
    });
  }

  static Future<void> togglePlugin(String id, bool enabled) async {
    final d = await db;
    await d.update('plugins', {'enabled': enabled ? 1 : 0},
        where: 'id = ?', whereArgs: [id]);
  }

  // ── 任务 ──
  static Future<void> saveTask(String id, String title, String status,
      {String result = ''}) async {
    final d = await db;
    await d.insert('tasks', {
      'id': id, 'title': title, 'status': status, 'result': result,
      'updated': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<List<Map<String, Object?>>> tasks() async {
    final d = await db;
    return d.query('tasks', orderBy: 'updated DESC', limit: 100);
  }
}
