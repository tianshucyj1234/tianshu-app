/// AI Key 配置
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/glass.dart';

/// AI 接入设置：每个用户配自己的 Key
class AiSettingsPage extends StatefulWidget {
  const AiSettingsPage({super.key});
  @override
  State<AiSettingsPage> createState() => _AiSettingsPageState();
}

class _AiSettingsPageState extends State<AiSettingsPage> {
  final _key = TextEditingController();
  final _model = TextEditingController(text: 'deepseek-chat');
  final _url = TextEditingController(
      text: 'https://api.deepseek.com/v1/chat/completions');

  bool _loading = true;
  bool _saving = false;
  String? _masked;
  bool _has = false;
  String _me = '';
  String _msg = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _me = SessionScope.of(context).name ?? '';
      _load();
    });
  }

  @override
  void dispose() {
    _key.dispose();
    _model.dispose();
    _url.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final j = await ApiClient.get('/api/ai/key?owner=${Uri.encodeComponent(_me)}');
      if (j is Map) {
        setState(() {
          _has = j['has'] == true;
          _masked = '${j['masked'] ?? ''}';
          if (j['model'] != null && '${j['model']}'.isNotEmpty) {
            _model.text = '${j['model']}';
          }
          if (j['base_url'] != null && '${j['base_url']}'.isNotEmpty) {
            _url.text = '${j['base_url']}';
          }
          _loading = false;
        });
        return;
      }
    } catch (_) {}
    setState(() => _loading = false);
  }

  Future<void> _save() async {
    setState(() { _saving = true; _msg = ''; });
    try {
      await ApiClient.post('/api/ai/key', {
        'owner': _me,
        'api_key': _key.text.trim(),
        'model': _model.text.trim(),
        'base_url': _url.text.trim(),
      });
      setState(() {
        _saving = false;
        _msg = _key.text.trim().isEmpty ? '已清除 Key' : '保存成功';
      });
      _key.clear();
      await _load();
    } on ApiException catch (e) {
      setState(() { _saving = false; _msg = '保存失败：${e.message}'; });
    } catch (e) {
      setState(() { _saving = false; _msg = '保存失败：$e'; });
    }
  }

  Widget _label(String t, String hint) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t, style: const TextStyle(fontSize: 13,
              fontWeight: FontWeight.w600, height: 1.4)),
          const SizedBox(height: 3),
          Text(hint, style: TextStyle(fontSize: 11.5,
              height: 1.5, color: Colors.black.withOpacity(0.42))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('AI 接入')),
      body: _loading
          ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
              children: [
                GlassCard(
                  child: Row(children: [
                    Container(
                      width: 34, height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCEBEC),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.key_outlined, size: 17,
                          color: Color(0xFF2E4E50)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_has ? '已配置' : '还没有配置 Key',
                              style: const TextStyle(fontSize: 13.5,
                                  fontWeight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          Text(_has ? (_masked ?? '') : '用你自己的额度调用模型',
                              style: TextStyle(fontSize: 11.5,
                                  color: Colors.black.withOpacity(0.45))),
                        ],
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 22),
                _label('API Key', '留空并保存 = 清除已配置的 Key'),
                TextField(
                  controller: _key,
                  obscureText: true,
                  style: const TextStyle(fontSize: 13.5),
                  decoration: const InputDecoration(hintText: 'sk-...'),
                ),
                const SizedBox(height: 20),
                _label('模型', '例如 deepseek-chat / gpt-4o-mini'),
                TextField(
                  controller: _model,
                  style: const TextStyle(fontSize: 13.5),
                  decoration: const InputDecoration(hintText: 'deepseek-chat'),
                ),
                const SizedBox(height: 20),
                _label('接口地址', '兼容 OpenAI 格式的完整地址'),
                TextField(
                  controller: _url,
                  style: const TextStyle(fontSize: 13),
                  maxLines: 2,
                  minLines: 1,
                  decoration: const InputDecoration(
                      hintText: 'https://api.deepseek.com/v1/chat/completions'),
                ),
                const SizedBox(height: 26),
                SizedBox(
                  height: 48,
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(width: 18, height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : const Text('保存'),
                  ),
                ),
                if (_msg.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Center(child: Text(_msg, style: TextStyle(
                      fontSize: 12.5,
                      color: _msg.startsWith('保存失败')
                          ? AppColor.danger
                          : AppColor.inkSoft))),
                ],
              ],
            ),
    );
  }
}
