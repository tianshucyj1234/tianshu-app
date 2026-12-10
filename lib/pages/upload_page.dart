/// 上传图片 / 视频
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/api.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';

/// 上传图片 / 视频
class UploadPage extends StatefulWidget {
  const UploadPage({super.key});
  @override
  State<UploadPage> createState() => _UploadPageState();
}

class _UploadPageState extends State<UploadPage> {
  final _picker = ImagePicker();
  File? _file;
  String _kind = 'image';
  bool _busy = false;
  double _progress = 0;
  String? _result;
  String? _err;

  Future<void> _pick(String kind) async {
    setState(() { _err = null; _result = null; _kind = kind; });
    try {
      final f = kind == 'image'
          ? await _picker.pickImage(source: ImageSource.gallery,
              imageQuality: 88, maxWidth: 2400)
          : await _picker.pickVideo(source: ImageSource.gallery,
              maxDuration: const Duration(minutes: 10));
      if (f == null) return;
      setState(() => _file = File(f.path));
    } catch (e) {
      setState(() => _err = '选择失败：$e');
    }
  }

  Future<void> _upload() async {
    if (_file == null) return;
    final me = SessionScope.of(context).name ?? '访客';
    setState(() { _busy = true; _err = null; _result = null; });
    try {
      final url = await ApiClient.uploadMedia(_file!, me);
      setState(() { _result = url; _busy = false; });
    } on ApiException catch (e) {
      setState(() { _err = e.message; _busy = false; });
    } catch (e) {
      setState(() { _err = '上传失败：$e'; _busy = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('上传')),
      body: MeshWavesBackground(
        child: ListView(padding: const EdgeInsets.all(18), children: [
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('选择内容', style: TextStyle(fontSize: 14,
                    fontWeight: FontWeight.w600)),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(child: OutlinedButton.icon(
                    onPressed: _busy ? null : () => _pick('image'),
                    icon: const Icon(Icons.image_outlined, size: 18),
                    label: const Text('图片'),
                  )),
                  const SizedBox(width: 10),
                  Expanded(child: OutlinedButton.icon(
                    onPressed: _busy ? null : () => _pick('video'),
                    icon: const Icon(Icons.videocam_outlined, size: 18),
                    label: const Text('视频'),
                  )),
                ]),
                const SizedBox(height: 10),
                Text('图片上限约 20MB，视频上限 200MB',
                    style: TextStyle(fontSize: 11.5,
                        color: Colors.black.withOpacity(0.35))),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (_file != null)
            GlassCard(
              child: Column(children: [
                _kind == 'image'
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(_file!, height: 200,
                            width: double.infinity, fit: BoxFit.cover),
                      )
                    : Container(
                        height: 120,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(.04),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.movie_outlined, size: 30,
                                color: Color(0x55000000)),
                            SizedBox(height: 8),
                            Text('已选择视频', style: TextStyle(fontSize: 12.5)),
                          ],
                        ),
                      ),
                const SizedBox(height: 10),
                Text(_file!.path.split('/').last,
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5,
                        color: Colors.black.withOpacity(0.4))),
                const SizedBox(height: 14),
                SizedBox(width: double.infinity, height: 46,
                  child: FilledButton(
                    onPressed: _busy ? null : _upload,
                    child: _busy
                        ? const SizedBox(width: 18, height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : const Text('上传'),
                  )),
              ]),
            ),
          if (_err != null) ...[
            const SizedBox(height: 12),
            Text(_err!, style: const TextStyle(
                color: AppColor.danger, fontSize: 13)),
          ],
          if (_result != null) ...[
            const SizedBox(height: 12),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('上传成功', style: TextStyle(fontSize: 13.5,
                      fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  SelectableText(_result!, style: const TextStyle(
                      fontSize: 12, height: 1.6)),
                ],
              ),
            ),
          ],
        ]),
      ),
    );
  }
}
