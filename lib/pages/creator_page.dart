/// 创作者中心：我的作品 + 上传入口
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/post_card.dart';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import '../core/session.dart';
import 'game_page.dart';

class CreatorPage extends StatefulWidget {
  const CreatorPage({super.key});
  @override
  State<CreatorPage> createState() => _CreatorPageState();
}

class _CreatorPageState extends State<CreatorPage> {
  List _mine = [];
  bool _loading = true;
  bool _busy = false;
  String? _msg;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _upload() async {
    try {
      final r = await FilePicker.platform.pickFiles(
          type: FileType.custom, allowedExtensions: ['zip', 'html', 'htm']);
      if (r == null || r.files.single.path == null) return;
      final f = File(r.files.single.path!);
      final mb = f.lengthSync() / 1024 / 1024;
      if (mb > 1024) { setState(() => _msg = '失败：超过 1GB'); return; }
      final session = SessionScope.of(context);
      if (session.net.cellular && mb > 20) {
        final ok = await showDialog<bool>(context: context,
          builder: (_) => AlertDialog(
            title: const Text('移动数据上传'),
            content: Text('作品包约 ${mb.toStringAsFixed(1)}MB，'
                '上传会消耗同等流量。'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false),
                  child: const Text('先不发')),
              FilledButton(onPressed: () => Navigator.pop(context, true),
                  child: const Text('上传')),
            ],
          ));
        if (ok != true) return;
      }
      setState(() { _busy = true; _msg = '上传中…'; });
      final data = await ApiClient.uploadWorkshop(
          f, r.files.single.name,
          user: session.name ?? '访客');
      setState(() {
        _busy = false;
        _msg = '上传成功，等待审核（ID ${data['id']}）';
      });
      _load();
    } catch (e) {
      setState(() { _busy = false; _msg = '失败：$e'; });
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final me = SessionScope.of(context).name ?? '';
    try {
      final j = await ApiClient.get('/api/workshop');
      final list = (j is List) ? j : [];
      setState(() {
        _mine = list.where((w) => w is Map && '${w['author']}' == me).toList();
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('创作者中心'), actions: [
        IconButton(onPressed: _load, icon: const Icon(Icons.refresh, size: 20)),
      ]),
      body: _loading
          ? const SkeletonList(count: 3)
          : ListView(padding: const EdgeInsets.all(14), children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('上传作品',
                          style: TextStyle(fontSize: 14,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Text('支持 ZIP 包（含 index.html）或单个 HTML，'
                          '最大 1GB。上传后在网页版管理端审核。',
                          style: TextStyle(fontSize: 12.5, height: 1.7,
                              color: Colors.black.withOpacity(0.45))),
                      const SizedBox(height: 14),
                      SizedBox(width: double.infinity, height: 44,
                        child: OutlinedButton(
                          onPressed: _busy ? null : _upload,
                          child: _busy
                              ? const SizedBox(width: 16, height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2))
                              : const Text('选择文件'),
                        )),
                      if (_msg != null) ...[
                        const SizedBox(height: 10),
                        Text(_msg!, style: TextStyle(fontSize: 12,
                            color: _msg!.startsWith('失败')
                                ? AppColor.danger
                                : AppColor.inkSoft)),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text('我的作品（${_mine.length}）',
                  style: TextStyle(fontSize: 12,
                      color: Colors.black.withOpacity(0.42))),
              const SizedBox(height: 8),
              if (_mine.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 40),
                  child: Center(child: Text('还没有作品',
                      style: TextStyle(fontSize: 13,
                          color: Colors.black.withOpacity(0.3)))),
                )
              else
                ..._mine.map((w) {
                  final m = w as Map;
                  final pending = '${m['status']}' == 'pending';
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: Icon(
                          pending ? Icons.hourglass_empty : Icons.extension,
                          size: 20,
                          color: pending ? AppColor.gold : AppColor.ink),
                      title: Text('${m['name'] ?? ''}'),
                      subtitle: Text(
                          '${pending ? '审核中' : '已发布'} · '
                          '${m['plays'] ?? 0} 次游玩',
                          style: AppText.meta),
                      trailing: pending
                          ? null
                          : const Icon(Icons.play_arrow, size: 18),
                      onTap: pending ? null : () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => GamePage(
                              id: '${m['id']}', title: '${m['name'] ?? '作品'}'))),
                    ),
                  );
                }),
            ]),
    );
  }
}
