import 'package:flutter/material.dart';

import '../models/news_category.dart';

/// Visual language for TVK News: neutral news-app surfaces with a red accent
/// and one accent colour per category.
class AppTheme {
  const AppTheme._();

  static const Color ink = Color(0xFF14181F);
  static const Color body = Color(0xFF37414E);
  static const Color muted = Color(0xFF66717F);
  static const Color background = Color(0xFFF3F4F6);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE1E5EA);
  static const Color accent = Color(0xFFC8102E);
  static const Color accentSoft = Color(0xFFFFF1F3);
  static const Color cachedBackground = Color(0xFFFFF4E5);
  static const Color cachedBorder = Color(0xFFF1D3A6);
  static const Color cachedText = Color(0xFF7A4800);

  /// Accent colour for a stored category key.
  static Color categoryColor(String category) {
    switch (category) {
      case NewsCategories.vijayPolitical:
        return const Color(0xFFC62828);
      case NewsCategories.partyNews:
        return const Color(0xFF9A5B00);
      case NewsCategories.officeBearers:
        return const Color(0xFF3949AB);
      case NewsCategories.members:
        return const Color(0xFF00695C);
      case NewsCategories.eventsAndMeetings:
        return const Color(0xFF6A1B9A);
      case NewsCategories.politicalReactions:
        return const Color(0xFF1565C0);
      case NewsCategories.controversies:
        return const Color(0xFF8D2B2B);
      case NewsCategories.importantAnnouncements:
        return const Color(0xFF2E7D32);
      default:
        return accent;
    }
  }

  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        brightness: Brightness.light,
      ).copyWith(surface: background, primary: accent, onPrimary: Colors.white),
      scaffoldBackgroundColor: background,
      fontFamily: 'NotoSansTamil',
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      dividerTheme: const DividerThemeData(color: border, thickness: 1, space: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: ink,
        contentTextStyle: const TextStyle(
          fontFamily: 'NotoSansTamil',
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        actionTextColor: const Color(0xFFFFC857),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: Colors.white,
          textStyle: const TextStyle(
            fontFamily: 'NotoSansTamil',
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
          ),
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accent,
          textStyle: const TextStyle(
            fontFamily: 'NotoSansTamil',
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: accent),
    );
  }
}
