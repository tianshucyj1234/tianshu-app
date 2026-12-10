/// 设计令牌与浅色/深色主题
import 'package:flutter/material.dart';

/// 设计令牌（参考 Coze 的克制留白 + 掘金的阅读节奏）
class AppColor {
  static const ink = Color(0xFF22383A);
  static const inkSoft = Color(0xFF466063);
  static const paper = Color(0xFFEEF3F3);
  static const card = Color(0xFFFFFFFF);
  static const line = Color(0x0F000000);
  static const lineStrong = Color(0x1A000000);
  static const gold = Color(0xFF7FA9AD);
  static const faint = Color(0x8A000000);
  static const success = Color(0xFF2E7D4F);
  static const danger = Color(0xFFC0392B);
}

class AppSpace {
  static const page = 18.0;
  static const gap = 12.0;
  static const cardPad = 18.0;
  static const section = 26.0;
}

class AppRadius {
  static const card = 16.0;
  static const chip = 8.0;
  static const sheet = 22.0;
}

class AppText {
  static const h1 = TextStyle(fontSize: 26, height: 1.35,
      fontWeight: FontWeight.w600, letterSpacing: 1.2, color: AppColor.ink);
  static const h2 = TextStyle(fontSize: 17, height: 1.45,
      fontWeight: FontWeight.w600, color: AppColor.ink);
  static const body = TextStyle(fontSize: 14.5, height: 1.85,
      color: AppColor.inkSoft);
  static const meta = TextStyle(fontSize: 11.5, height: 1.4,
      color: AppColor.faint);
  static const section = TextStyle(fontSize: 12, height: 1.4,
      letterSpacing: .6, fontWeight: FontWeight.w600,
      color: Color(0x8A000000));
}

ThemeData buildDarkTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF7FA9AD),
    brightness: Brightness.dark,
  );
  return ThemeData(
    useMaterial3: true,
    pageTransitionsTheme: _fadeTransitions,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: const Color(0xFF1E2A2B),
    cardColor: const Color(0xFF243132),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      titleTextStyle: TextStyle(color: Color(0xFFE6EEED),
          fontSize: 17.5, fontWeight: FontWeight.w600, letterSpacing: .5),
    ),
    cardTheme: CardThemeData(
      elevation: 0, color: const Color(0xFF243132), margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: const BorderSide(color: Color(0x14FFFFFF)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true, fillColor: const Color(0xFF202B2C),
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Color(0x1AFFFFFF))),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Color(0x1AFFFFFF))),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Color(0xFF7FA9AD), width: 1.3)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFF7FA9AD),
        foregroundColor: const Color(0xFF0E1516),
        minimumSize: const Size(0, 46),
        textStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
    ),
    dividerTheme: const DividerThemeData(
        color: Color(0x14FFFFFF), thickness: 1, space: 1),
  );
}

/// 可选主题色（青灰 / 黛蓝 / 墨绿 / 赭石 / 米白）
const accentColors = <String, Color>{
  'cyan': Color(0xFF5E8A8D),
  'ink': Color(0xFF3A4A4F),
  'moss': Color(0xFF4E6B57),
  'clay': Color(0xFF8A6A55),
  'sand': Color(0xFF8C8371),
};

const _fadeTransitions = PageTransitionsTheme(builders: {
  TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
  TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
  TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
  TargetPlatform.macOS: FadeUpwardsPageTransitionsBuilder(),
  TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
});

ThemeData buildTheme([String accent = 'cyan']) {
  final scheme = ColorScheme.fromSeed(
    seedColor: accentColors[accent] ?? accentColors['cyan']!,
    brightness: Brightness.light,
  ).copyWith(surface: AppColor.paper);

  return ThemeData(
    useMaterial3: true,
    pageTransitionsTheme: _fadeTransitions,
    colorScheme: scheme,
    scaffoldBackgroundColor: const Color(0xFFF2F6F6),
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColor.paper,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
          color: AppColor.ink, fontSize: 17.5,
          fontWeight: FontWeight.w600, letterSpacing: .5),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: AppColor.card,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: const BorderSide(color: AppColor.line),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColor.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
      hintStyle: const TextStyle(color: Color(0x61000000), fontSize: 13.5),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: AppColor.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: AppColor.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: AppColor.ink, width: 1.3),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColor.ink,
        foregroundColor: Colors.white,
        elevation: 0,
        textStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13)),
        minimumSize: const Size(0, 46),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColor.ink,
        side: const BorderSide(color: AppColor.lineStrong),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13)),
        minimumSize: const Size(0, 46),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 62,
      indicatorColor: const Color(0xFFEFE8D8),
      indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12)),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 11, fontWeight: FontWeight.w500)),
    ),
    dividerTheme: const DividerThemeData(
        color: AppColor.line, thickness: 1, space: 1),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColor.ink,
      contentTextStyle: const TextStyle(fontSize: 13.5),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: const Color(0xFFF1EDE3),
      side: BorderSide.none,
      labelStyle: const TextStyle(fontSize: 12, color: AppColor.inkSoft),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.chip)),
    ),
  );
}
