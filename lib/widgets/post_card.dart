import 'package:flutter/material.dart';
import '../core/models.dart';
import '../core/theme.dart';

/// 帖子卡片：左侧强调条 + 克制留白（参考掘金/Coze 的阅读节奏）
class PostCard extends StatelessWidget {
  final Post post;
  final VoidCallback? onTap;
  const PostCard({super.key, required this.post, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(post.title,
                  maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16, height: 1.45,
                      fontWeight: FontWeight.w600, color: AppColor.ink)),
              if (post.body.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(post.body,
                    maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13.5, height: 1.75,
                        color: Colors.black.withOpacity(0.52))),
              ],
              const SizedBox(height: 14),
              Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1EDE3),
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
      ),
    );
  }
}

/// 骨架屏：加载时占位，避免白屏跳动
class SkeletonList extends StatelessWidget {
  final int count;
  const SkeletonList({super.key, this.count = 4});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 20),
      itemCount: count,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (c, i) => Container(
        height: 108,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColor.line),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final String title;
  final String? hint;
  final IconData icon;
  const EmptyState({super.key, required this.title, this.hint,
      this.icon = Icons.inbox_outlined});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 34, color: Colors.black.withOpacity(0.12)),
        const SizedBox(height: 16),
        Text(title, style: TextStyle(fontSize: 14.5,
            color: Colors.black.withOpacity(0.5))),
        if (hint != null) ...[
          const SizedBox(height: 8),
          Text(hint!, style: TextStyle(fontSize: 12.5,
              color: Colors.black.withOpacity(0.3))),
        ],
      ]),
    );
  }
}

class ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const ErrorState({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.cloud_off, size: 30,
            color: Colors.black.withOpacity(0.15)),
        const SizedBox(height: 14),
        Text(message, style: TextStyle(fontSize: 13.5,
            color: Colors.black.withOpacity(0.55))),
        const SizedBox(height: 18),
        OutlinedButton(onPressed: onRetry, child: const Text('重试')),
      ]),
    );
  }
}
