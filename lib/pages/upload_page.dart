/// 上传图片 / 视频
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/api.dart';
import '../core/session.dart';
import '../core/network.dart';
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
      final net = SessionScope.of(context).net;
      final cellular = net.cellular && SessionScope.of(context).saveData;
      final f = kind == 'image'
          ? await _picker.pickImage(source: ImageSource.gallery,
              // 移动数据下自动降清晰度 + 缩尺寸，省流量
              imageQuality: cellular ? 72 : 88,
              maxWidth: cellular ? 1600 : 2400)
          : await _picker.pickVideo(source: ImageSource.gallery,
              maxDuration: Duration(
                  minutes: SessionScope.of(context).net.cellular ? 2 : 10));
      if (f == null) return;
      setState(() => _file = File(f.path));
    } catch (e) {
      setState(() => _err = '选择失败：$e');
    }
  }

  Future<void> _upload() async {
    if (_file == null) return;
    final session = SessionScope.of(context);
    final net = session.net;

    // 移动数据下，大文件先确认（避免流量突增）
    if (net.cellular) {
      final mb = (_file!.lengthSync() / 1024 / 1024);
      if (mb > 5) {
        final ok = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('移动数据上传'),
            content: Text('文件约 ${mb.toStringAsFixed(1)}MB。\n'
                '已自动压缩画质，流量约 ${mb.toStringAsFixed(1)}MB。'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false),
                  child: const Text('先不发')),
              FilledButton(onPressed: () => Navigator.pop(context, true),
                  child: const Text('发送')),
            ],
          ),
        );
        if (ok != true) return;
      }
    }
    if (!net.online) {
      setState(() => _err = '当前没有网络，连上后再试');
      return;
    }
    final me = session.name ?? '访客';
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
      body: ListView(padding: const EdgeInsets.all(18), children: [
          Builder(builder: (c) {
            final net = SessionScope.of(c).net;
            if (!net.cellular) return const SizedBox.shrink();
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF4E5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Row(children: [
                Icon(Icons.signal_cellular_alt, size: 16,
                    color: Color(0xFFB26A00)),
                SizedBox(width: 8),
                Expanded(child: Text('移动数据模式 · 已自动压缩画质省流量',
                    style: TextStyle(fontSize: 12,
                        color: Color(0xFFB26A00)))),
              ]),
            );
          }),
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
      );
  }
}