import 'package:flutter/material.dart';

/// 设计令牌：颜色 / 圆角 / 间距
class AppColor {
  static const ink = Color(0xFF1B1815);
  static const paper = Color(0xFFF7F5EF);
  static const card = Colors.white;
  static const line = Color(0x14000000);
  static const gold = Color(0xFFB08D3E);
  static const faint = Color(0x73000000);
}

class AppSpace {
  static const page = 16.0;
  static const gap = 10.0;
  static const cardPad = 16.0;
}

class AppRadius {
  static const card = 14.0;
  static const sheet = 20.0;
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColor.ink,
    brightness: Brightness.light,
  ).copyWith(surface: AppColor.paper);

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColor.paper,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColor.paper,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: AppColor.ink, fontSize: 17, fontWeight: FontWeight.w600,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: AppColor.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: const BorderSide(color: AppColor.line),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColor.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColor.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColor.ink, width: 1.2),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: const Color(0xFFEDE7D8),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
    ),
  );
}
