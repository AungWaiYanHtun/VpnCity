import 'package:flutter/material.dart';

import '../config.dart';
import 'festive.dart';

class AppColors {
  static const gold = Color(0xFFF5B301);
  static const goldDeep = Color(0xFFC88A00);
  static const darkBg = Color(0xFF0D0E12);
  static const darkCard = Color(0xFF181A21);
  static const darkCard2 = Color(0xFF22252E);
  static const lightBg = Color(0xFFF6F4EE);
  static const good = Color(0xFF2ECC71);
  static const ok = Color(0xFFF1C40F);
  static const bad = Color(0xFFE74C3C);
}

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final fest = dark && festiveOn; // navy Christmas colours in dark mode
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.gold,
    brightness: b,
    primary: AppColors.gold,
    onPrimary: Colors.black,
    surface: fest ? FestiveColors.card : (dark ? AppColors.darkCard : Colors.white),
  );
  return ThemeData(
    useMaterial3: true,
    brightness: b,
    colorScheme: scheme,
    scaffoldBackgroundColor: fest ? FestiveColors.bottom : (dark ? AppColors.darkBg : AppColors.lightBg),
    appBarTheme: AppBarTheme(
      backgroundColor: fest ? Colors.transparent : (dark ? AppColors.darkBg : AppColors.lightBg),
      elevation: 0,
      centerTitle: true,
      scrolledUnderElevation: 0,
    ),
    cardTheme: CardThemeData(
      color: fest ? FestiveColors.card : (dark ? AppColors.darkCard : Colors.white),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: fest ? FestiveColors.card : (dark ? AppColors.darkCard : Colors.white),
      indicatorColor: AppColors.gold.withValues(alpha: 0.22),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
            fontSize: 12,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            color: s.contains(WidgetState.selected) ? AppColors.gold : null,
          )),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
            color: s.contains(WidgetState.selected) ? AppColors.gold : null,
          )),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: fest ? FestiveColors.card2 : (dark ? AppColors.darkCard2 : const Color(0xFFEDEAE2)),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.gold,
        foregroundColor: Colors.black,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: AppColors.gold,
      indicatorColor: AppColors.gold,
      dividerColor: Colors.transparent,
    ),
  );
}

Color pingColor(int? ms) {
  if (ms == null) return Colors.grey;
  if (ms < 0) return AppColors.bad;
  if (ms <= AppConfig.pingGoodMs) return AppColors.good;
  if (ms <= AppConfig.pingOkMs) return AppColors.ok;
  return AppColors.bad;
}
