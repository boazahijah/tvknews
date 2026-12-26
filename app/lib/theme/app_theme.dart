import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/news_category.dart';

/// Visual language for TVK Daily News, built around the TVK party colours: the deep
/// red and golden yellow of the TVK flag. Surfaces stay warm and readable for
/// long Tamil text, while the app bar, chips, cards and category accents carry
/// the red–yellow identity.
class AppTheme {
  const AppTheme._();

  // -- TVK brand palette (flag: red bands top & bottom, yellow in the middle) --
  static const Color tvkRed = Color(0xFFC1121F);
  static const Color tvkRedDark = Color(0xFF8A0E1B);
  static const Color tvkRedDeep = Color(0xFF3D0810);
  static const Color tvkYellow = Color(0xFFFFC72C);
  static const Color tvkYellowSoft = Color(0xFFFFF3D2);
  static const Color tvkYellowBorder = Color(0xFFEFCF7E);
  static const Color onAccent = Color(0xFFFFFFFF);

  // -- Warm neutrals derived from the brand palette ---------------------------
  static const Color ink = Color(0xFF221614);
  static const Color body = Color(0xFF463632);
  static const Color muted = Color(0xFF7C6B65);
  static const Color background = Color(0xFFFFF8EF);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFF0E2D0);
  static const Color accent = tvkRed;
  static const Color accentDark = tvkRedDark;
  static const Color accentSoft = Color(0xFFFDEDED);
  static const Color cachedBackground = tvkYellowSoft;
  static const Color cachedBorder = tvkYellowBorder;
  static const Color cachedText = Color(0xFF6B4A00);

  /// Accent colour for a stored category key. All eight accents live in the
  /// TVK family — reds, maroons, rusts and golds — so category pills stay
  /// distinguishable while the feed as a whole reads as party-branded.
  static Color categoryColor(String category) {
    switch (category) {
      case NewsCategories.vijayPolitical:
        return tvkRed; // TVK red
      case NewsCategories.partyNews:
        return const Color(0xFF8E1426); // deep maroon
      case NewsCategories.officeBearers:
        return const Color(0xFF9A5B00); // dark amber
      case NewsCategories.members:
        return const Color(0xFFB03A00); // burnt orange
      case NewsCategories.eventsAndMeetings:
        return const Color(0xFF9D174D); // wine red
      case NewsCategories.politicalReactions:
        return const Color(0xFF9C3B12); // rust
      case NewsCategories.controversies:
        return const Color(0xFF6B1626); // deep maroon
      case NewsCategories.importantAnnouncements:
        return const Color(0xFF806000); // dark gold
      default:
        return accent;
    }
  }

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: Brightness.light,
    ).copyWith(
      primary: accent,
      onPrimary: onAccent,
      secondary: tvkYellow,
      onSecondary: tvkRedDeep,
      surface: background,
      onSurface: ink,
      outline: border,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      fontFamily: 'NotoSansTamil',
    );

    return base.copyWith(
      // Light header so news photos (often red-backed for TVK stories) and the
      // red–yellow flag badge do not merge into the bar. The party identity
      // sits in the badge, the flag ribbon below the bar and red icons.
      appBarTheme: const AppBarTheme(
        backgroundColor: surface,
        foregroundColor: ink,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: accent),
        actionsIconTheme: IconThemeData(color: accent),
        titleTextStyle: TextStyle(
          fontFamily: 'NotoSansTamil',
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: ink,
        ),
      ),
      dividerTheme: const DividerThemeData(color: border, thickness: 1, space: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: tvkRedDeep,
        contentTextStyle: const TextStyle(
          fontFamily: 'NotoSansTamil',
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        actionTextColor: tvkYellow,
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
          foregroundColor: onAccent,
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
