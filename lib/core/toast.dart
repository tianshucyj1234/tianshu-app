/// 统一失败提示：不暴露技术细节，只说人话
import 'package:flutter/material.dart';

void showFail(BuildContext context, [String what = '操作']) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(_friendly(what)),
    duration: const Duration(seconds: 2),
  ));
}

String _friendly(String what) {
  switch (what) {
    case '页面':
      return '此页面暂时打不开，稍后再试';
    case '加载':
      return '内容没加载出来，下拉重试一下';
    case '关注':
      return '关注失败了，稍后再试';
    case '取消关注':
      return '取消关注失败了';
    case '好友':
      return '好友申请没发出去，稍后再试';
    case '通过':
      return '通过失败了';
    case '拒绝':
      return '操作没成功';
    case '收藏':
      return '收藏没成功';
    case '点赞':
      return '点赞没成功';
    case '删除':
      return '删除失败了';
    case '提交':
      return '提交没成功，检查一下内容';
    case '保存':
      return '保存失败了';
    default:
      return '$what没成功，稍后再试';
  }
}
