/// 板块
class Board {
  final String id;
  final String name;
  final String desc;
  const Board(this.id, this.name, this.desc);

  static const all = <Board>[
    Board('general', '综合', '什么都能聊'),
    Board('tech', '技术', '代码、工具、踩坑记录'),
    Board('ai', 'AI', '模型、提示词、Agent 实践'),
    Board('share', '分享', '作品、资源、好物'),
    Board('game', '游戏', '在玩的、自己做的'),
    Board('art', '创作', '绘画、音乐、文字'),
    Board('life', '生活', '日常、心情、求助'),
    Board('study', '学习', '读书、课程、笔记'),
    Board('qa', '问答', '有问题来这里'),
    Board('feedback', '反馈', '功能建议与 bug'),
    Board('meta', '站务', '公告与规则'),
  ];

  static String nameOf(String id) {
    for (final b in all) { if (b.id == id) return b.name; }
    return id;
  }
}

/// 帖子
class Post {
  final String id;
  final String board;
  final String title;
  final String body;
  final String author;
  final int replies;
  final int? ts;
  final bool pinned;
  final int likes;
  final String avatar;

  Post({
    required this.id, required this.board, required this.title,
    required this.body, required this.author,
    this.replies = 0, this.ts, this.pinned = false, this.likes = 0, this.avatar = '',
  });

  factory Post.fromJson(Map j) => Post(
    id: '${j['id'] ?? ''}',
    board: '${j['board'] ?? ''}',
    title: '${j['title'] ?? ''}',
    body: '${j['body'] ?? ''}',
    author: '${j['author'] ?? ''}',
    replies: (j['replies'] is num) ? (j['replies'] as num).toInt() : 0,
    ts: (j['ts'] is num) ? (j['ts'] as num).toInt() : null,
    pinned: j['pinned'] == 1 || j['pinned'] == true,
    likes: (j['likes'] is num) ? (j['likes'] as num).toInt() : 0,
    avatar: '${j['avatar'] ?? ''}',
  );

  static List<Post> listFrom(dynamic raw) {
    if (raw is! List) return const [];
    return raw.whereType<Map>().map(Post.fromJson).toList();
  }
}

/// 评论
class Reply {
  final String author;
  final String body;
  final int? ts;
  Reply({required this.author, required this.body, this.ts});

  factory Reply.fromJson(Map j) => Reply(
    author: '${j['author'] ?? '?'}',
    body: '${j['body'] ?? ''}',
    ts: (j['ts'] is num) ? (j['ts'] as num).toInt() : null,
  );

  static List<Reply> listFrom(dynamic raw) {
    if (raw is! List) return const [];
    return raw.whereType<Map>().map(Reply.fromJson).toList();
  }
}

/// 用户
class UserLite {
  final String name;
  final int xp;
  final int? no;
  UserLite({required this.name, this.xp = 0, this.no});

  factory UserLite.fromJson(Map j) => UserLite(
    name: '${j['name'] ?? ''}',
    xp: (j['xp'] is num) ? (j['xp'] as num).toInt() : 0,
    no: (j['no'] is num) ? (j['no'] as num).toInt() : null,
  );
}

/// 会话
class Conv {
  final String id;
  final String name;
  final List members;
  Conv({required this.id, required this.name, this.members = const []});

  factory Conv.fromJson(Map j) => Conv(
    id: '${j['id'] ?? ''}',
    name: '${j['name'] ?? ''}',
    members: (j['members'] is List) ? j['members'] as List : const [],
  );

  static List<Conv> listFrom(dynamic raw) {
    if (raw is! List) return const [];
    return raw.whereType<Map>().map(Conv.fromJson).toList();
  }
}

/// 时间格式化
String timeAgo(int? ts) {
  if (ts == null) return '';
  final d = DateTime.fromMillisecondsSinceEpoch(ts);
  final diff = DateTime.now().difference(d);
  if (diff.inSeconds < 60) return '刚刚';
  if (diff.inMinutes < 60) return '${diff.inMinutes} 分钟前';
  if (diff.inHours < 24) return '${diff.inHours} 小时前';
  if (diff.inDays < 30) return '${diff.inDays} 天前';
  final m = d.month.toString().padLeft(2, '0');
  final dd = d.day.toString().padLeft(2, '0');
  return '${d.year}-$m-$dd';
}
