/// 帖子卡片、骨架屏、空态、错误态
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/api.dart';
import '../core/models.dart';
import '../core/session.dart';
import '../core/theme.dart';
import 'glass.dart';

/// 帖子卡片：左侧强调条 + 克制留白（参考掘金/Coze 的阅读节奏）
String? _firstImage(String body) {
  for (final line in body.split('\n')) {
    final t = line.trim().toLowerCase();
    if (t.startsWith('http') &&
        (t.endsWith('.png') || t.endsWith('.jpg') ||
         t.endsWith('.jpeg') || t.endsWith('.gif') || t.endsWith('.webp'))) {
      return line.trim();
    }
  }
  return null;
}

class PostCard extends StatefulWidget {
  final Post post;
  final VoidCallback? onTap;
  const PostCard({super.key, required this.post, this.onTap});

  @override
  State<PostCard> createState() => _PostCardState();
}

String _stripLinks(String body) {
  final out = <String>[];
  for (final line in body.split('\n')) {
    final t = line.trim().toLowerCase();
    if (t.startsWith('http') &&
        (t.endsWith('.png') || t.endsWith('.jpg') || t.endsWith('.jpeg') ||
         t.endsWith('.gif') || t.endsWith('.webp') || t.endsWith('.mp4'))) {
      continue;
    }
    out.add(line);
  }
  return out.join('\n').trim();
}

class _PostCardState extends State<PostCard> {
  int _likes = 0;
  bool _liked = false;
  bool _init = false;

  Post get post => widget.post;
  VoidCallback? get onTap => widget.onTap;

  @override
  void initState() {
    super.initState();
    _likes = post.likes;
    _init = true;
  }

  Future<void> _like() async {
    try {
      final me = SessionScope.of(context).name ?? '';
      final r = await ApiClient.post('/api/posts/${post.id}/like', {'name': me});
      if (!mounted || r is! Map) return;
      setState(() {
        if (r['likes'] is num) _likes = (r['likes'] as num).toInt();
        if (r['liked'] is bool) _liked = r['liked'] as bool;
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: onTap,
      onLongPress: () {
        Clipboard.setData(ClipboardData(
            text: 'https://www.tianshucyj.top:8443/#/post/${post.id}'));
      },
      child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 0, 0, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (post.pinned)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFC0392B).withOpacity(.10),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: const Text('置顶',
                        style: TextStyle(fontSize: 9.5,
                            color: Color(0xFFC0392B),
                            fontWeight: FontWeight.w600)),
                  ),
                ),
              Text(post.title,
                  maxLines: 3, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16, height: 1.45,
                      fontWeight: FontWeight.w600, color: AppColor.ink)),
              if (_stripLinks(post.body).isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(_stripLinks(post.body),
                    maxLines: 3, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13.5, height: 1.75,
                        color: Colors.black.withOpacity(0.52))),
              ],
              if (_firstImage(post.body) != null) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(_firstImage(post.body)!,
                      height: 140, width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (c, e, st) => const SizedBox.shrink()),
                ),
              ],
              const SizedBox(height: 12),
              Row(children: [
                const Spacer(),
                InkWell(
                  onTap: _like,
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 3),
                    child: Row(children: [
                      Icon(_liked ? Icons.favorite : Icons.favorite_border,
                          size: 15,
                          color: _liked
                              ? const Color(0xFFC0455E)
                              : Colors.black.withOpacity(.35)),
                      const SizedBox(width: 4),
                      Text('$_likes', style: TextStyle(fontSize: 11,
                          color: _liked
                              ? const Color(0xFFC0455E)
                              : Colors.black.withOpacity(.35))),
                    ]),
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                ClipOval(
                  child: SizedBox(
                    width: 18, height: 18,
                    child: post.avatar.isEmpty
                        ? Container(
                            color: const Color(0xFFDCEBEC),
                            alignment: Alignment.center,
                            child: Text(
                                post.author.isEmpty
                                    ? '?' : post.author.characters.first,
                                style: const TextStyle(fontSize: 9,
                                    color: Color(0xFF2E4E50))),
                          )
                        : Image.network(
                            ApiClient.mediaUrl(post.avatar),
                            fit: BoxFit.cover,
                            errorBuilder: (c, e, st) => Container(
                              color: const Color(0xFFDCEBEC),
                              alignment: Alignment.center,
                              child: Text(
                                  post.author.isEmpty
                                      ? '?' : post.author.characters.first,
                                  style: const TextStyle(fontSize: 9,
                                      color: Color(0xFF2E4E50))),
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCEBEC),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(Board.nameOf(post.board),
                      style: const TextStyle(fontSize: 10.5,
                          color: AppColor.inkSoft)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${post.author} · ${post.replies} 评论 · ${timeAgo(post.ts)}',
                    overflow: TextOverflow.ellipsis,
                    style: AppText.meta,
                  ),
                ),
                Icon(Icons.chevron_right,
                    size: 16, color: Colors.black.withOpacity(0.18)),
              ]),
            ],
          ),
      ),
    );
  }
}

/// 骨架屏：加载时占位，避免白屏跳动
class SkeletonList extends StatefulWidget {
  final int count;
  const SkeletonList({super.key, this.count = 3});
  @override
  State<SkeletonList> createState() => _SkeletonListState();
}

class _SkeletonListState extends State<SkeletonList>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1400))
    ..repeat();

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 56),
      child: Center(
        child: AnimatedBuilder(
          animation: _c,
          builder: (c, _) {
            final t = _c.value;
            return SizedBox(
              width: 54, height: 54,
              child: Stack(alignment: Alignment.center, children: [
                for (var i = 0; i < 2; i++)
                  Builder(builder: (_) {
                    final p = (t + i * .5) % 1.0;
                    final r = 6 + 20 * Curves.easeOutCubic.transform(p);
                    return Container(
                      width: r * 2, height: r * 2,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF5E8A8D)
                              .withOpacity(.22 * (1 - p)),
                          width: 1,
                        ),
                      ),
                    );
                  }),
                Container(
                  width: 5, height: 5,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFF5E8A8D),
                  ),
                ),
              ]),
            );
          },
        ),
      ),
    );
  }
}

/// 空态：统一的"这里还没有东西"
class EmptyState extends StatelessWidget {
  final String title;
  final String? hint;
  final IconData icon;
  const EmptyState({super.key, required this.title, this.hint,
      this.icon = Icons.inbox_outlined});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 34,
              color: Colors.black.withOpacity(.14)),
          const SizedBox(height: 14),
          Text(title, textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5,
                  color: Colors.black.withOpacity(.45))),
          if (hint != null) ...[
            const SizedBox(height: 6),
            Text(hint!, textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5,
                    color: Colors.black.withOpacity(.32))),
          ],
        ],
      ),
    );
  }
}

/// 错误态：加载失败 + 重试
class ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  const ErrorState({super.key, required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 44),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.cloud_off_outlined, size: 32,
              color: Colors.black.withOpacity(.14)),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center,
              maxLines: 3, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12.5,
                  color: Colors.black.withOpacity(.45))),
          if (onRetry != null) ...[
            const SizedBox(height: 14),
            OutlinedButton(onPressed: onRetry,
                child: const Text('重试',
                    style: TextStyle(fontSize: 12.5))),
          ],
        ],
      ),
    );
  }
}
