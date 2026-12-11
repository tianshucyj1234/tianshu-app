/// 发帖面板
import 'package:flutter/material.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/drafts.dart';
import '../core/api.dart';
import '../core/session.dart';
import '../core/models.dart';

class ComposeSheet extends StatefulWidget {
  final String defaultBoard;
  const ComposeSheet({super.key, this.defaultBoard = 'general'});

  @override
  State<ComposeSheet> createState() => _ComposeSheetState();
}

class _ComposeSheetState extends State<ComposeSheet> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  final _picker = ImagePicker();
  bool _uploading = false;
  final List<String> _preview = [];
  late String _board = widget.defaultBoard;
  bool _busy = false;
  String? _err;

  Future<void> _addImage() async {
    final me = SessionScope.of(context).name ?? '访客';
    try {
      // 支持一次选多张（最多 9 张）
      final files = await _picker.pickMultiImage(
          imageQuality: 80, maxWidth: 1600, limit: 9);
      if (files.isEmpty) return;
      setState(() => _uploading = true);
      for (final f in files) {
        final url = await ApiClient.uploadMedia(File(f.path), me);
        setState(() {
          _preview.add(url);
          _body.text = '${_body.text}\n$url\n';
        });
      }
      setState(() => _uploading = false);
    } catch (e) {
      setState(() => _uploading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('插入失败：$e')));
      }
    }
  }

  static const _draftKey = 'compose_draft';

  /// 恢复草稿
  Future<void> _loadDraft() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final d = sp.getString(_draftKey);
      if (d != null && d.isNotEmpty && _body.text.isEmpty) {
        _body.text = d;
      }
    } catch (_) {}
  }

  /// 存草稿（输入时就存，退出不丢）
  Future<void> clearDraft() async {
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.remove(_draftKey);
    } catch (_) {}
  }

  Future<void> _saveDraft() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final t = _body.text.trim();
      if (t.isEmpty) {
        await sp.remove(_draftKey);
      } else {
        await sp.setString(_draftKey, t);
      }
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    _loadDraft();
    _body.addListener(_saveDraft);
  }

  Future<void> _saveToList() async {
    final t = _title.text.trim();
    final b = _body.text.trim();
    if (t.isEmpty && b.isEmpty) return;
    await Drafts.save(Draft(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      board: _board,
      title: t,
      body: b,
      ts: DateTime.now().millisecondsSinceEpoch,
    ));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已存到草稿箱')));
    }
  }

  @override
  void dispose() {
    _body.removeListener(_saveDraft);
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final t = _title.text.trim();
    if (t.length < 2) { setState(() => _err = '标题至少 2 个字'); return; }
    setState(() { _busy = true; _err = null; });
    try {
      await ApiClient.post('/api/posts', {
        'board': _board, 'title': t,
        'body': _body.text.trim().isEmpty ? t : _body.text.trim(),
      });
      await clearDraft();
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      setState(() { _busy = false; _err = e.message; });
    } catch (_) {
      setState(() { _busy = false; _err = '发布失败'; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 18, right: 18, top: 18,
        bottom: MediaQuery.of(context).viewInsets.bottom + 18,
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          const Text('发新帖', style: TextStyle(fontSize: 16,
              fontWeight: FontWeight.w600)),
          const Spacer(),
          TextButton(onPressed: () => Navigator.pop(context),
              child: const Text('取消')),
        ]),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 6, children: Board.all.map((b) =>
          ChoiceChip(
            label: Text(b.name),
            selected: _board == b.id,
            onSelected: (_) => setState(() => _board = b.id),
          )).toList()),
        const SizedBox(height: 14),
        TextField(controller: _title, maxLength: 80,
            decoration: const InputDecoration(
                labelText: '标题', hintText: '一句话说清主题')),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _uploading ? null : _addImage,
            icon: _uploading
                ? const SizedBox(width: 14, height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.image_outlined, size: 17),
            label: Text(_uploading ? '上传中…' : '插入图片（可多选）',
                style: const TextStyle(fontSize: 12.5)),
          ),
        ),
        if (_preview.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SizedBox(
              height: 72,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _preview.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (c, i) => ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(_preview[i],
                      width: 72, height: 72, fit: BoxFit.cover,
                      errorBuilder: (c, e, st) => const Icon(
                          Icons.broken_image_outlined, size: 20)),
                ),
              ),
            ),
          ),
        TextField(controller: _body, maxLines: 6,
            decoration: const InputDecoration(
                labelText: '正文', hintText: '可以留空，默认用标题',
                alignLabelWithHint: true)),
        if (_err != null) ...[
          const SizedBox(height: 8),
          Text(_err!, style: const TextStyle(color: Colors.red, fontSize: 13)),
        ],
        const SizedBox(height: 14),
        SizedBox(width: double.infinity, height: 48,
          child: FilledButton(
            onPressed: _busy ? null : _send,
            child: Text(_busy ? '发布中…' : '发布'),
          )),
      ]),
    );
  }
}
