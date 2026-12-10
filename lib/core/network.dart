/// 网络状态：WiFi / 移动数据 / 无网，切换时通知
import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

enum NetKind { wifi, mobile, none, unknown }

class NetStatus extends ChangeNotifier {
  NetKind _kind = NetKind.unknown;
  StreamSubscription? _sub;
  final List<VoidCallback> _onReconnect = [];

  NetKind get kind => _kind;
  bool get online => _kind == NetKind.wifi || _kind == NetKind.mobile;
  bool get cellular => _kind == NetKind.mobile;

  String get label {
    switch (_kind) {
      case NetKind.wifi: return 'WiFi';
      case NetKind.mobile: return '移动数据';
      case NetKind.none: return '无网络';
      default: return '未知';
    }
  }

  Future<void> start() async {
    try {
      final r = await Connectivity().checkConnectivity();
      _kind = _map(r);
      notifyListeners();
      _sub = Connectivity().onConnectivityChanged.listen((r) {
        final old = _kind;
        _kind = _map(r);
        notifyListeners();
        // 从「无网」恢复到「有网」时，触发补发
        if (old == NetKind.none && online) {
          for (final f in List.of(_onReconnect)) {
            try { f(); } catch (_) {}
          }
        }
      });
    } catch (_) {
      _kind = NetKind.unknown;
      notifyListeners();
    }
  }

  NetKind _map(dynamic r) {
    final list = (r is List) ? r : [r];
    if (list.contains(ConnectivityResult.wifi) ||
        list.contains(ConnectivityResult.ethernet)) return NetKind.wifi;
    if (list.contains(ConnectivityResult.mobile)) return NetKind.mobile;
    if (list.contains(ConnectivityResult.none)) return NetKind.none;
    return NetKind.unknown;
  }

  void onReconnect(VoidCallback f) => _onReconnect.add(f);

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
