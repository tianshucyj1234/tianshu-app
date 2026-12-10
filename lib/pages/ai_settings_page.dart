/// AI Key 配置
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../widgets/post_card.dart';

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

  @override
  void initState() {
    super.initState();
    _load();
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
      final me = await ApiClient.get('/api/me');
      _me = (me is Map && me['name'] != null) ? '${me['name']}' : '';
      if (_me.isEmpty) { setState(() => _loading = false); return; }
      final j = await ApiClient.get('/api/ai/key?owner=${Uri.encodeComponent(_me)}');
      if (j is Map) {
        setState(() {
          _has = j['has'] == true;
          _masked = j['masked']?.toString();
          if (_has) {
            _model.text = '${j['model'] ?? 'deepseek-chat'}';
            _url.text = '${j['base_url'] ?? _url.text}';
          }
          _loading = false;
        });
      } else {
        setState(() => _loading = false);
      }
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (_me.isEmpty) return;
    setState(() => _saving = true);
    try {
      await ApiClient.post('/api/ai/key', {
        'owner': _me,
        'api_key': _key.text.trim(),
        'model': _model.text.trim(),
        'base_url': _url.text.trim(),
      });
      _key.clear();
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('已保存')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('保存失败：$e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI 接入')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.all(18), children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_has ? '已配置（${_masked ?? ''}）' : '还没有配置 Key',
                          style: const TextStyle(fontSize: 13.5,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      Text('Key 只存在论坛服务器，用于代表你调用模型。'
                          '填在这里等于用你自己的额度。',
                          style: TextStyle(fontSize: 12,
                              height: 1.7,
                              color: Colors.black.withOpacity(0.45))),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(controller: _key, obscureText: true,
                  decoration: const InputDecoration(
                      labelText: 'API Key',
                      hintText: 'sk-…',
                      helperText: '留空并保存 = 清除已配置的 Key')),
              const SizedBox(height: 14),
              TextField(controller: _model,
                  decoration: const InputDecoration(
                      labelText: '模型', hintText: 'deepseek-chat')),
              const SizedBox(height: 14),
              TextField(controller: _url,
                  decoration: const InputDecoration(
                      labelText: '接口地址',
                      hintText: 'https://api.deepseek.com/v1/chat/completions')),
              const SizedBox(height: 22),
              SizedBox(height: 48,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? '保存中…' : '保存'),
                )),
            ]),
    );
  }
}
