import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/news_category.dart';

/// Visual language for Arasiyal Seithi, built around an original brand palette:
/// deep red, golden yellow and warm cream (matching the news-card app mark).
/// Surfaces stay warm and readable for long Tamil text, while the app bar,
/// chips, cards and category accents carry the red–gold identity.
///
/// A matching warm dark palette powers the optional dark mode. The [Color]
/// constants below are the light palette (also used by the share card); widgets
/// that follow the active theme use the `*Of(context)` helpers instead.
class AppTheme {
  const AppTheme._();

  // -- Brand palette (deep red, golden yellow and warm cream) ----------------
  static const Color tvkRed = Color(0xFFC1121F);
  static const Color tvkRedDark = Color(0xFF8A0E1B);
  static const Color tvkRedDeep = Color(0xFF3D0810);
  static const Color tvkYellow = Color(0xFFFFC72C);
  static const Color tvkYellowSoft = Color(0xFFFFF3D2);
  static const Color tvkYellowBorder = Color(0xFFEFCF7E);
  static const Color onAccent = Color(0xFFFFFFFF);

  // -- Warm neutrals derived from the brand palette (light theme) -------------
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

  // -- Warm dark palette (dark mode) ------------------------------------------
  static const Color darkBackground = Color(0xFF130E0D);
  static const Color darkSurface = Color(0xFF1F1715);
  static const Color darkSurfaceRaised = Color(0xFF2A201D);
  static const Color darkBorder = Color(0xFF3B2C28);
  static const Color darkInk = Color(0xFFFFF4E8);
  static const Color darkBody = Color(0xFFE7D8D1);
  static const Color darkMuted = Color(0xFFBBAAA3);
  static const Color darkAccent = Color(0xFFFF6E75);
  static const Color darkAccentDark = Color(0xFFFFB4B7);
  static const Color darkAccentSoft = Color(0xFF3A1A1D);
  static const Color darkCachedBackground = Color(0xFF352B12);
  static const Color darkCachedBorder = Color(0xFF6B571F);
  static const Color darkCachedText = Color(0xFFFFD66B);

  static bool isDark(BuildContext context) => Theme.of(context).brightness == Brightness.dark;

  static Color inkOf(BuildContext context) => isDark(context) ? darkInk : ink;
  static Color bodyOf(BuildContext context) => isDark(context) ? darkBody : body;
  static Color mutedOf(BuildContext context) => isDark(context) ? darkMuted : muted;
  static Color surfaceOf(BuildContext context) => isDark(context) ? darkSurface : surface;
  static Color raisedSurfaceOf(BuildContext context) =>
      isDark(context) ? darkSurfaceRaised : surface;
  static Color backgroundOf(BuildContext context) => isDark(context) ? darkBackground : background;
  static Color borderOf(BuildContext context) => isDark(context) ? darkBorder : border;
  static Color accentOf(BuildContext context) => isDark(context) ? darkAccent : accent;
  static Color accentDarkOf(BuildContext context) => isDark(context) ? darkAccentDark : accentDark;
  static Color accentSoftOf(BuildContext context) => isDark(context) ? darkAccentSoft : accentSoft;
  static Color cachedBackgroundOf(BuildContext context) =>
      isDark(context) ? darkCachedBackground : cachedBackground;
  static Color cachedBorderOf(BuildContext context) =>
      isDark(context) ? darkCachedBorder : cachedBorder;
  static Color cachedTextOf(BuildContext context) => isDark(context) ? darkCachedText : cachedText;

  static List<BoxShadow> cardShadowOf(BuildContext context) {
    if (isDark(context)) {
      return [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.42),
          blurRadius: 22,
          offset: const Offset(0, 8),
        ),
      ];
    }
    return [
      BoxShadow(
        color: tvkRedDark.withValues(alpha: 0.10),
        blurRadius: 20,
        offset: const Offset(0, 7),
      ),
    ];
  }

  /// Accent colour for a stored category key. All eight accents live in the
  /// brand family — reds, maroons, rusts and golds — so category pills stay
  /// distinguishable while the feed keeps its warm identity.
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

  /// Category accent that stays legible on the active theme's surfaces: the
  /// deep colours above on cream, lightened versions on the warm dark surface.
  static Color categoryColorOf(BuildContext context, String category) {
    final base = categoryColor(category);
    if (!isDark(context)) return base;
    return Color.lerp(base, Colors.white, 0.42)!;
  }

  static ThemeData get light => _build(Brightness.light);

  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDarkTheme = brightness == Brightness.dark;
    final bg = isDarkTheme ? darkBackground : background;
    final surfaceColor = isDarkTheme ? darkSurface : surface;
    final inkColor = isDarkTheme ? darkInk : ink;
    final mutedColor = isDarkTheme ? darkMuted : muted;
    final borderColor = isDarkTheme ? darkBorder : border;
    final accentColor = isDarkTheme ? darkAccent : accent;
    final accentDarkColor = isDarkTheme ? darkAccentDark : accentDark;

    final scheme = ColorScheme.fromSeed(
      seedColor: tvkRed,
      brightness: brightness,
    ).copyWith(
      primary: tvkRed,
      onPrimary: onAccent,
      secondary: tvkYellow,
      onSecondary: tvkRedDeep,
      surface: bg,
      onSurface: inkColor,
      outline: borderColor,
      outlineVariant: borderColor,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: brightness,
      scaffoldBackgroundColor: bg,
      fontFamily: 'NotoSansTamil',
    );

    return base.copyWith(
      // The header follows the theme (light cream bar in light mode, warm dark
      // surface in dark mode) so news photos and the brand mark stand out. The
      // brand identity sits in the mark, the gradient accent bar and the icons.
      appBarTheme: AppBarTheme(
        backgroundColor: surfaceColor,
        foregroundColor: inkColor,
        systemOverlayStyle: isDarkTheme ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: accentColor),
        actionsIconTheme: IconThemeData(color: accentColor),
        titleTextStyle: TextStyle(
          fontFamily: 'NotoSansTamil',
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: inkColor,
        ),
      ),
      dividerTheme: DividerThemeData(color: borderColor, thickness: 1, space: 1),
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
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surfaceColor,
        modalBackgroundColor: surfaceColor,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surfaceColor,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          fontFamily: 'NotoSansTamil',
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: inkColor,
        ),
        contentTextStyle: TextStyle(
          fontFamily: 'NotoSansTamil',
          fontSize: 14,
          height: 1.55,
          color: isDarkTheme ? darkBody : body,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: tvkRed,
          foregroundColor: onAccent,
          disabledBackgroundColor: tvkRed.withValues(alpha: 0.45),
          disabledForegroundColor: Colors.white.withValues(alpha: 0.8),
          textStyle: const TextStyle(
            fontFamily: 'NotoSansTamil',
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
          ),
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: accentColor,
          side: BorderSide(color: accentColor),
          textStyle: const TextStyle(
            fontFamily: 'NotoSansTamil',
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accentColor,
          textStyle: const TextStyle(
            fontFamily: 'NotoSansTamil',
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      iconTheme: IconThemeData(color: isDarkTheme ? darkInk : ink),
      listTileTheme: ListTileThemeData(
        textColor: inkColor,
        iconColor: accentColor,
        subtitleTextStyle: TextStyle(
          fontFamily: 'NotoSansTamil',
          fontSize: 12.5,
          height: 1.45,
          color: mutedColor,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: accentColor),
      tooltipTheme: TooltipThemeData(
        textStyle: TextStyle(
          fontFamily: 'NotoSansTamil',
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
          color: isDarkTheme ? darkBackground : Colors.white,
        ),
      ),
      // Keep the aux accent variables referenced for readability/contrast.
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: accentDarkColor,
        selectionColor: tvkRed.withValues(alpha: 0.28),
        selectionHandleColor: accentDarkColor,
      ),
    );
  }
}
