/// 插件中心与市场
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/local_db.dart';
import '../core/theme.dart';
import 'dart:convert';
import '../widgets/post_card.dart';

/// 插件中心：本地插件（离线可用）+ 服务器插件
class PluginsPage extends StatefulWidget {
  const PluginsPage({super.key});
  @override
  State<PluginsPage> createState() => _PluginsPageState();
}

class _PluginsPageState extends State<PluginsPage> {
  List<Map<String, Object?>> _local = [];
  List _remote = [];
  List _market = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final local = await LocalDb.plugins();
      final j = await ApiClient.get('/api/plugins');
      final mk = await ApiClient.get('/api/plugins/market');
      setState(() {
        _local = local;
        _remote = (j is List) ? j : [];
        _market = (mk is List) ? mk : [];
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('插件'), actions: [
        IconButton(onPressed: _load, icon: const Icon(Icons.refresh, size: 20)),
      ]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final name = TextEditingController();
          final ok = await showDialog<bool>(
            context: context,
            builder: (_) => AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.sheet)),
              title: const Text('新建插件'),
              content: TextField(controller: name,
                  decoration: const InputDecoration(labelText: '插件名')),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context, false),
                    child: const Text('取消')),
                FilledButton(onPressed: () => Navigator.pop(context, true),
                    child: const Text('创建')),
              ],
            ),
          );
          if (ok == true && name.text.trim().isNotEmpty) {
            await LocalDb.addPlugin(name.text.trim(), 'tool', '{}');
            _load();
          }
        },
        icon: const Icon(Icons.add, size: 18),
        label: const Text('新建'),
      ),
      body: _loading
          ? const SkeletonList(count: 3)
          : ListView(padding: const EdgeInsets.all(14), children: [
              Text('本地插件',
                  style: TextStyle(fontSize: 12,
                      color: Colors.black.withOpacity(0.42))),
              const SizedBox(height: 8),
              if (_local.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: Text('还没有本地插件',
                      style: TextStyle(fontSize: 13,
                          color: Colors.black.withOpacity(0.3)))),
                )
              else
                ..._local.map((p) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: SwitchListTile(
                    title: Text('${p['name']}'),
                    subtitle: Text('${p['kind']}',
                        style: AppText.meta),
                    value: (p['enabled'] as int? ?? 1) == 1,
                    onChanged: (v) async {
                      await LocalDb.togglePlugin('${p['id']}', v);
                      _load();
                    },
                  ),
                )),
              const SizedBox(height: 18),
              Text('服务器插件',
                  style: TextStyle(fontSize: 12,
                      color: Colors.black.withOpacity(0.42))),
              const SizedBox(height: 8),
              if (_remote.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: Text('服务器上没有插件',
                      style: TextStyle(fontSize: 13,
                          color: Colors.black.withOpacity(0.3)))),
                )
              else
                ..._remote.map((p) {
                  final m = p as Map;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const Icon(Icons.extension_outlined, size: 20),
                      title: Text('${m['name'] ?? ''}'),
                      subtitle: Text('${m['kind'] ?? ''}',
                          style: AppText.meta),
                      trailing: PopupMenuButton<String>(
                        icon: const Icon(Icons.more_horiz, size: 18),
                        onSelected: (v) async {
                          final id = '${m['id']}';
                          if (v == 'edit') {
                            final ctl = TextEditingController(
                                text: '${m['config'] ?? '{}'}');
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (_) => AlertDialog(
                                title: const Text('编辑配置'),
                                content: TextField(
                                  controller: ctl, maxLines: 6,
                                  style: const TextStyle(fontSize: 12),
                                  decoration: const InputDecoration(
                                      hintText: '{"url":"https://..."}'),
                                ),
                                actions: [
                                  TextButton(
                                      onPressed: () =>
                                          Navigator.pop(context, false),
                                      child: const Text('取消')),
                                  FilledButton(
                                      onPressed: () =>
                                          Navigator.pop(context, true),
                                      child: const Text('保存')),
                                ],
                              ),
                            );
                            if (ok == true) {
                              try {
                                jsonDecode(ctl.text);
                              } catch (_) {
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content:
                                          Text('配置必须是合法 JSON')));
                                }
                                return;
                              }
                              await ApiClient.post('/api/plugins',
                                  {'id': id, 'config': ctl.text});
                              if (mounted) _load();
                            }
                          } else if (v == 'publish') {
                            await ApiClient.post('/api/plugins/publish',
                                {'id': id, 'desc': '${m['desc'] ?? ''}'});
                            if (mounted) _load();
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text('编辑配置')),
                          PopupMenuItem(value: 'publish', child: Text('上架到市场')),
                        ],
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 18),
              Text('插件市场',
                  style: TextStyle(fontSize: 12,
                      color: Colors.black.withOpacity(0.42))),
              const SizedBox(height: 8),
              if (_market.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Center(child: Text('市场里还没有插件',
                      style: TextStyle(fontSize: 13,
                          color: Colors.black.withOpacity(0.3)))),
                )
              else
                ..._market.map((p) {
                  final m = p as Map;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const Icon(Icons.storefront_outlined, size: 20),
                      title: Text('${m['name'] ?? ''}'),
                      subtitle: Text(
                          '${m['desc'] ?? '无简介'} · ${m['installs'] ?? 0} 次安装',
                          maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12)),
                      trailing: TextButton(
                        onPressed: () async {
                          await ApiClient.post(
                              '/api/plugins/${m['id']}/install', {});
                          _load();
                        },
                        child: const Text('安装'),
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 70),
            ]),
    );
  }
}
