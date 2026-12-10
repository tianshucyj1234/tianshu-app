import 'package:flutter/material.dart';
import '../core/models.dart';
import '../core/theme.dart';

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
          padding: const EdgeInsets.all(AppSpace.cardPad),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(post.title,
                  maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16,
                      fontWeight: FontWeight.w600, height: 1.4)),
              const SizedBox(height: 8),
              Text(post.body,
                  maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13.5, height: 1.7,
                      color: Colors.black.withOpacity(0.55))),
              const SizedBox(height: 12),
              Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1EDE3),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(Board.nameOf(post.board),
                      style: const TextStyle(fontSize: 11)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${post.author} · ${post.replies} 评论 · ${timeAgo(post.ts)}',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5,
                        color: Colors.black.withOpacity(0.38)),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

/// 空状态
class EmptyState extends StatelessWidget {
  final String title;
  final String? hint;
  const EmptyState({super.key, required this.title, this.hint});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(title, style: TextStyle(fontSize: 15,
            color: Colors.black.withOpacity(0.5))),
        if (hint != null) ...[
          const SizedBox(height: 8),
          Text(hint!, style: TextStyle(fontSize: 12.5,
              color: Colors.black.withOpacity(0.32))),
        ],
      ]),
    );
  }
}

/// 错误 + 重试
class ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const ErrorState({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(message, style: const TextStyle(color: Colors.redAccent)),
        const SizedBox(height: 14),
        OutlinedButton(onPressed: onRetry, child: const Text('重试')),
      ]),
    );
  }
}
