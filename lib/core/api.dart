/// HTTP 客户端：多地址回退、统一错误、上传
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

/// 统一错误类型
class ApiException implements Exception {
  final int? code;
  final String message;
  ApiException(this.message, [this.code]);
  @override
  String toString() => message;
}

/// 轻量 HTTP 客户端：超时、重试、错误归一化
class ApiClient {
  static const List<String> _bases = [
    'https://www.tianshucyj.top:8443',
    'http://47.111.106.14:8080',
  ];
  static String base = _bases.first;
  static String? token;

  static const _timeout = Duration(seconds: 15);
  static const _retry = 2;

  /// 401 回调：由 Session 注册，用于强制登出
  static void Function()? onUnauthorized;

  static Map<String, String> get _headers => {
        'Content-Type': 'application/json; charset=utf-8',
        if (token != null && token!.isNotEmpty) 'Authorization': 'Bearer $token',
      };


  /// DELETE（可带额外头，如管理密钥）
  static Future<dynamic> delete(String path,
      {Map<String, String>? headers}) async {
    Object? last;
    for (final b in [base, ..._bases.where((x) => x != base)]) {
      try {
        final r = await http
            .delete(Uri.parse('$b$path'),
                headers: {..._headers, ...?headers})
            .timeout(_timeout);
        base = b;
        return _decode(r);
      } catch (e) {
        last = e;
      }
    }
    throw ApiException(_friendly(last));
  }

  /// 把服务器返回的相对路径补成完整地址
  static String mediaUrl(String p) {
    if (p.isEmpty) return '';
    if (p.startsWith('http')) return p;
    if (p.startsWith('/')) return '$base$p';
    return '$base/$p';
  }

  /// 依次尝试所有地址，成功一个就固定下来
  static Future<dynamic> get(String path,
      {Map<String, String>? headers}) async {
    Object? last;
    final order = [base, ..._bases.where((b) => b != base)];
    for (final b in order) {
      for (var i = 0; i <= _retry; i++) {
        try {
          final r = await http
              .get(Uri.parse('$b$path'), headers: {..._headers, ...?headers})
              .timeout(_timeout);
          base = b;
          return _decode(r);
        } catch (e) {
          last = e;
          await Future.delayed(Duration(milliseconds: 250 * (i + 1)));
        }
      }
    }
    throw ApiException(_friendly(last));
  }

  static Future<dynamic> post(String path, Map<String, dynamic> body,
      {Map<String, String>? headers}) async {
    Object? last;
    final order = [base, ..._bases.where((b) => b != base)];
    for (final b in order) {
      for (var i = 0; i <= _retry; i++) {
        try {
          final r = await http
              .post(Uri.parse('$b$path'),
                  headers: {..._headers, ...?headers},
                  body: jsonEncode(body))
              .timeout(const Duration(seconds: 20));
          base = b;
          return _decode(r);
        } catch (e) {
          last = e;
          await Future.delayed(Duration(milliseconds: 250 * (i + 1)));
        }
      }
    }
    throw ApiException(_friendly(last));
  }

  /// 上传文件（图片/视频）→ 返回服务器路径
  static Future<String> uploadMedia(File file, String name) async {
    Object? last;
    final order = [base, ..._bases.where((b) => b != base)];
    for (final b in order) {
      try {
        final req = http.MultipartRequest('POST', Uri.parse('$b/api/media?user=$name'));
        if (token != null && token!.isNotEmpty) {
          req.headers['Authorization'] = 'Bearer $token';
        }
        final lower = file.path.toLowerCase();
        String mime = 'image/jpeg';
        if (lower.endsWith('.png')) mime = 'image/png';
        else if (lower.endsWith('.gif')) mime = 'image/gif';
        else if (lower.endsWith('.webp')) mime = 'image/webp';
        else if (lower.endsWith('.mp4')) mime = 'video/mp4';
        else if (lower.endsWith('.mov')) mime = 'video/quicktime';
        else if (lower.endsWith('.webm')) mime = 'video/webm';
        req.files.add(await http.MultipartFile.fromPath(
            'file', file.path,
            contentType: MediaType.parse(mime)));
        final streamed = await req.send().timeout(const Duration(minutes: 5));
        final resp = await http.Response.fromStream(streamed);
        final data = _decode(resp);
        base = b;
        if (data is Map && (data['url'] != null || data['path'] != null)) {
          return '${data['url'] ?? data['path']}';
        }
        throw ApiException('上传返回异常');
      } catch (e) {
        last = e;
      }
    }
    throw ApiException(_friendly(last));
  }

  /// 上传作品包（zip / html）
  static Future<Map> uploadWorkshop(File file, String name,
      {String user = '访客', String desc = ''}) async {
    Object? last;
    for (final b in [base, ..._bases.where((x) => x != base)]) {
      try {
        final req = http.MultipartRequest('POST', Uri.parse(
            '$b/api/workshop/upload?user=${Uri.encodeComponent(user)}'
            '&name=${Uri.encodeComponent(name)}'
            '&desc=${Uri.encodeComponent(desc)}'));
        final lower = file.path.toLowerCase();
        String mime = 'image/jpeg';
        if (lower.endsWith('.png')) mime = 'image/png';
        else if (lower.endsWith('.gif')) mime = 'image/gif';
        else if (lower.endsWith('.webp')) mime = 'image/webp';
        else if (lower.endsWith('.mp4')) mime = 'video/mp4';
        else if (lower.endsWith('.mov')) mime = 'video/quicktime';
        else if (lower.endsWith('.webm')) mime = 'video/webm';
        req.files.add(await http.MultipartFile.fromPath(
            'file', file.path,
            contentType: MediaType.parse(mime)));
        final st = await req.send().timeout(const Duration(minutes: 10));
        final resp = await http.Response.fromStream(st);
        final data = _decode(resp);
        base = b;
        if (data is Map && data['ok'] == true) return data;
        throw ApiException('上传失败');
      } catch (e) {
        last = e;
      }
    }
    throw ApiException(_friendly(last));
  }

  static dynamic _decode(http.Response r) {
    final text = utf8.decode(r.bodyBytes);
    dynamic data;
    try { data = text.isEmpty ? null : jsonDecode(text); } catch (_) { data = text; }
    if (r.statusCode >= 200 && r.statusCode < 300) return data;
    if (r.statusCode == 401) {
      try { onUnauthorized?.call(); } catch (_) {}
      throw ApiException('登录已失效，请重新登录', 401);
    }
    final msg = (data is Map && data['detail'] != null)
        ? '${data['detail']}'
        : '请求失败（${r.statusCode}）';
    throw ApiException(msg, r.statusCode);
  }

  static String _friendly(Object? e) {
    final s = '$e';
    if (s.contains('TimeoutException')) return '请求超时';
    if (s.contains('HandshakeException')) return '安全连接失败（证书问题）';
    if (s.contains('SocketException')) return '连接不上服务器（端口被拦？）';
    if (s.contains('ClientException')) return '网络请求失败：$s';
    return '网络错误：$s';
  }
}
