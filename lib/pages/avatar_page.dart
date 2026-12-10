/// 换头像：只允许选图片，选完直接上传并保存到资料
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/api.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';

class AvatarPage extends StatefulWidget {
  const AvatarPage({super.key});
  @override
  State<AvatarPage> createState() => _AvatarPageState();
}

class _AvatarPageState extends State<AvatarPage> {
  final _picker = ImagePicker();
  File? _file;
  bool _busy = false;
  String? _msg;

  Future<void> _pick(ImageSource src) async {
    setState(() { _msg = null; });
    try {
      final f = await _picker.pickImage(
          source: src, imageQuality: 70, maxWidth: 512, maxHeight: 512);
      if (f == null) return;
      setState(() => _file = File(f.path));
    } catch (e) {
      setState(() => _msg = '选择失败：$e');
    }
  }

  Future<void> _save() async {
    if (_file == null) return;
    final me = SessionScope.of(context).name ?? '';
    if (me.isEmpty) {
      setState(() => _msg = '没有登录');
      return;
    }
    setState(() { _busy = true; _msg = null; });
    try {
      final url = await ApiClient.uploadMedia(_file!, me);
      await ApiClient.post('/api/profile', {
        'name': me,
        'avatar': url,
        // 其余字段留空 → 服务端保留原有称号/勋章/简介
      });
      setState(() { _busy = false; _msg = '头像已更新'; });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('头像已更新')));
      }
    } on ApiException catch (e) {
      setState(() { _busy = false; _msg = '失败：${e.message}'; });
    } catch (e) {
      setState(() { _busy = false; _msg = '失败：$e'; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('换头像')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 30),
        children: [
          Center(
            child: Container(
              width: 132, height: 132,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFDCEBEC),
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(.08),
                      blurRadius: 18, offset: const Offset(0, 8)),
                ],
                image: _file == null
                    ? null
                    : DecorationImage(
                        image: FileImage(_file!), fit: BoxFit.cover),
              ),
              child: _file == null
                  ? const Icon(Icons.person, size: 46, color: Color(0xFF7FA9AD))
                  : null,
            ),
          ),
          const SizedBox(height: 24),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _busy ? null : () => _pick(ImageSource.camera),
                icon: const Icon(Icons.photo_camera_outlined, size: 18),
                label: const Text('拍照'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _busy ? null : () => _pick(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: const Text('相册'),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          Text('头像会自动压缩到 512px 再上传（约 30~80KB）',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.5,
                  color: Colors.black.withOpacity(.42))),
          const SizedBox(height: 24),
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: (_busy || _file == null) ? null : _save,
              child: _busy
                  ? const SizedBox(width: 18, height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Text('保存头像'),
            ),
          ),
          if (_msg != null) ...[
            const SizedBox(height: 14),
            Center(child: Text(_msg!, style: TextStyle(fontSize: 12.5,
                color: _msg!.startsWith('失败')
                    ? AppColor.danger : AppColor.inkSoft))),
          ],
        ],
      ),
    );
  }
}
