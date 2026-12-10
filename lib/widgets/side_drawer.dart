/// 侧边栏：收纳底部导航没有的功能
import 'dart:ui';
import 'package:flutter/material.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../pages/admin_page.dart';
import '../pages/agent_page.dart';
import '../pages/ai_settings_page.dart';
import '../pages/creator_page.dart';
import '../pages/drafts_page.dart';
import '../pages/tasks_page.dart';
import '../pages/friends_page.dart';
import '../pages/inbox_page.dart';
import '../pages/level_page.dart';
import '../pages/events_page.dart';
import '../pages/library_page.dart';
import '../pages/points_market_page.dart';
import '../pages/market_page.dart';
import '../pages/media_page.dart';
import '../pages/my_posts_page.dart';
import '../pages/notices_page.dart';
import '../pages/plugins_page.dart';
import '../pages/search_page.dart';
import '../pages/upload_page.dart';
import '../pages/workshop_page.dart';

class SideDrawer extends StatelessWidget {
  const SideDrawer({super.key});

  void _go(BuildContext context, Widget page) {
    Navigator.of(context).pop();          // 先关抽屉
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Drawer(
      backgroundColor: Colors.transparent,
      elevation: 0,
      width: 288,
      child: ClipRRect(
        borderRadius: const BorderRadius.horizontal(right: Radius.circular(22)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
          child: Container(
            color: dark
                ? const Color(0xFF243132).withOpacity(.90)
                : Colors.white.withOpacity(.80),
            child: SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(0, 8, 0, 24),
                children: [
                  _header(context, session),
                  const SizedBox(height: 6),
                  _group('发现'),
                  _item(context, Icons.search, '搜索', const SearchPage()),
                  _item(context, Icons.campaign_outlined, '公告', const NoticesPage()),
                  _item(context, Icons.perm_media_outlined, '媒体', const MediaPage()),
                  _item(context, Icons.leaderboard_outlined, '排行榜', const LevelPage()),
                  _group('创作'),
                  _item(context, Icons.menu_book_outlined, '藏书阁', const LibraryPage()),
                  _item(context, Icons.event_available_outlined, '活动厅', const EventsPage()),
                  _item(context, Icons.savings_outlined, '市场', const PointsMarketPage()),
                  _item(context, Icons.handyman_outlined, '创意工坊', const WorkshopPage()),
                  _item(context, Icons.brush_outlined, '创作者中心', const CreatorPage()),
                  _item(context, Icons.cloud_upload_outlined, '上传', const UploadPage()),
                  _group('我的内容'),
                  _item(context, Icons.task_alt, '任务大厅', const TasksPage()),
                  _item(context, Icons.drafts_outlined, '草稿箱', const DraftsPage()),
                  _item(context, Icons.article_outlined, '我的帖子', const MyListPage()),
                  _item(context, Icons.star_outline, '我的收藏',
                      const MyListPage(favorites: true)),
                  _item(context, Icons.inbox_outlined, '收件箱', const InboxPage()),
                  _item(context, Icons.people_outline, '好友', const FriendsPage()),
                  _group('AI 与扩展'),
                  _item(context, Icons.auto_awesome, 'AI Agent', const AgentPage()),
                  _item(context, Icons.key_outlined, 'AI 接入', const AiSettingsPage()),
                  _item(context, Icons.extension_outlined, '插件中心', const PluginsPage()),
                  _item(context, Icons.storefront_outlined, '插件市场', const MarketPage()),
                  ListTile(
                    dense: true,
                    visualDensity: VisualDensity.compact,
                    leading: Icon(Icons.admin_panel_settings_outlined, size: 19,
                        color: dark ? Colors.white70 : AppColor.inkSoft),
                    title: Text('管理端', style: TextStyle(fontSize: 13.5,
                        color: dark ? Colors.white : AppColor.ink)),
                    trailing: const Icon(Icons.chevron_right, size: 16),
                    onTap: () {
                      final ctrl = TextEditingController();
                      showDialog<bool>(
                        context: context,
                        builder: (dctx) => AlertDialog(
                          title: const Text('管理密钥'),
                          content: TextField(
                            controller: ctrl, obscureText: true,
                            decoration: const InputDecoration(hintText: '输入管理密钥'),
                          ),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(dctx, false),
                                child: const Text('取消')),
                            FilledButton(onPressed: () => Navigator.pop(dctx, true),
                                child: const Text('进入')),
                          ],
                        ),
                      ).then((ok) {
                        if (ok == true) _go(context, AdminPage(adminKey: ctrl.text.trim()));
                      });
                    },
                  ),
                  _group('设置'),
                  _switchItem(context, Icons.dark_mode_outlined, '深色模式',
                      session.dark, (_) => session.toggleDark()),
                  _switchItem(context, Icons.data_saver_on_outlined, '节省流量',
                      session.saveData, (_) => session.toggleSaveData()),
                  _item(context, Icons.person_outline, '我的主页', null),
                  const Divider(height: 24),
                  ListTile(
                    leading: const Icon(Icons.logout, size: 19,
                        color: Color(0xFFC0392B)),
                    title: const Text('退出登录',
                        style: TextStyle(fontSize: 13.5,
                            color: Color(0xFFC0392B))),
                    onTap: () async {
                      Navigator.of(context).pop();
                      await session.signOut();
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, Session session) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 16, 12),
      child: Row(children: [
        Container(
          width: 42, height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: dark ? Colors.white12 : const Color(0xFFE3EDED),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text('枢', style: TextStyle(fontSize: 18,
              fontWeight: FontWeight.w600,
              color: dark ? Colors.white70 : AppColor.ink)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(session.name ?? '未登录',
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: dark ? Colors.white : AppColor.ink)),
              const SizedBox(height: 3),
              Text('天枢论坛', style: TextStyle(fontSize: 11,
                  color: (dark ? Colors.white : Colors.black).withOpacity(.45))),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _group(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 6),
      child: Text(title, style: TextStyle(
          fontSize: 10.5, letterSpacing: 1.4,
          color: Colors.black.withOpacity(.35),
          fontWeight: FontWeight.w600)),
    );
  }

  Widget _item(BuildContext context, IconData icon, String label, Widget? page) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ListTile(
      dense: true,
      visualDensity: VisualDensity.compact,
      leading: Icon(icon, size: 19,
          color: dark ? Colors.white70 : AppColor.inkSoft),
      title: Text(label, style: TextStyle(fontSize: 13.5,
          color: dark ? Colors.white : AppColor.ink)),
      trailing: const Icon(Icons.chevron_right, size: 16),
      onTap: () {
        if (page != null) {
          _go(context, page);
        } else {
          Navigator.of(context).pop();
        }
      },
    );
  }

  Widget _switchItem(BuildContext context, IconData icon, String label,
      bool value, ValueChanged<bool> onChanged) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SwitchListTile.adaptive(
      dense: true,
      secondary: Icon(icon, size: 19,
          color: dark ? Colors.white70 : AppColor.inkSoft),
      title: Text(label, style: TextStyle(fontSize: 13.5,
          color: dark ? Colors.white : AppColor.ink)),
      value: value,
      onChanged: onChanged,
    );
  }
}
