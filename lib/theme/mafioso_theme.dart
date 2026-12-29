import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Thamra-inspired Dark Noir & Soft Light Design Tokens for Mafioso (مافيوسو).
class MafiosoColors {
  // Brand Gradients
  static const Color crimsonStart = Color(0xFFF43F5E);
  static const Color crimsonEnd = Color(0xFFC81E3A);
  static const Color crimson = Color(0xFFE11D48);
  static const Color crimsonDark = Color(0xFF9F162D);
  static const Color crimsonTonal = Color(0xFF33141D);

  static const Color cobaltStart = Color(0xFF3B82F6);
  static const Color cobaltEnd = Color(0xFF2563EB);
  static const Color cobalt = Color(0xFF2563EB);
  static const Color cobaltBright = Color(0xFF3B82F6);
  static const Color cobaltTonal = Color(0xFF16243D);
  static const Color cobaltTonalText = Color(0xFF60A5FA);

  static const Color emeraldStart = Color(0xFF10B981);
  static const Color emeraldEnd = Color(0xFF059669);
  static const Color emerald = Color(0xFF059669);
  static const Color emeraldBright = Color(0xFF10B981);
  static const Color emeraldTonal = Color(0xFF0F2D25);

  static const Color amberStart = Color(0xFFF59E0B);
  static const Color amberEnd = Color(0xFFEA580C);
  static const Color amber = Color(0xFFD97706);
  static const Color amberTonal = Color(0xFF2E2212);
  static const Color amberText = Color(0xFFFBBF24);

  // Dark Noir Ambient Palette (Default)
  static const Color darkBg = Color(0xFF0B101B);
  static const Color darkCard = Color(0xFF141B2D);
  static const Color darkCardElevated = Color(0xFF1B243B);
  static const Color darkSheet = Color(0xFF161E31);
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFF94A3B8);
  static const Color darkTextMuted = Color(0xFF64748B);

  // Soft Light Palette (Thamra-inspired)
  static const Color lightBg = Color(0xFFF4F7FB);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightCardElevated = Color(0xFFEEF3FA);
  static const Color lightSheet = Color(0xFFFFFFFF);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF475569);
  static const Color lightTextMuted = Color(0xFF94A3B8);

  // Legacy aliases for smooth compatibility
  static const Color background = darkBg;
  static const Color surface = darkCard;
  static const Color surfaceBorder = Color(0xFF232E47);
  static const Color bottomSheet = darkSheet;
  static const Color surfaceElevated = darkCardElevated;
  static const Color textPrimary = darkTextPrimary;
  static const Color textSecondary = darkTextSecondary;
  static const Color textMuted = darkTextMuted;
}

/// Adaptive theme-aware palette accessed via `context.mafioso`.
class MafiosoPalette {
  final bool isDark;
  const MafiosoPalette(this.isDark);

  Color get bg => isDark ? MafiosoColors.darkBg : MafiosoColors.lightBg;
  Color get card => isDark ? MafiosoColors.darkCard : MafiosoColors.lightCard;
  Color get cardElevated =>
      isDark ? MafiosoColors.darkCardElevated : MafiosoColors.lightCardElevated;
  Color get sheet => isDark ? MafiosoColors.darkSheet : MafiosoColors.lightSheet;
  Color get textPrimary =>
      isDark ? MafiosoColors.darkTextPrimary : MafiosoColors.lightTextPrimary;
  Color get textSecondary => isDark
      ? MafiosoColors.darkTextSecondary
      : MafiosoColors.lightTextSecondary;
  Color get textMuted =>
      isDark ? MafiosoColors.darkTextMuted : MafiosoColors.lightTextMuted;

  Color get cobaltSoftBg =>
      isDark ? const Color(0xFF162442) : const Color(0xFFE8F1FF);
  Color get cobaltSoftFg =>
      isDark ? const Color(0xFF60A5FA) : const Color(0xFF1D4ED8);

  Color get crimsonSoftBg =>
      isDark ? const Color(0xFF331522) : const Color(0xFFFFEBF0);
  Color get crimsonSoftFg =>
      isDark ? const Color(0xFFFB7185) : const Color(0xFFC81E3A);

  Color get emeraldSoftBg =>
      isDark ? const Color(0xFF0E2C25) : const Color(0xFFE6F9F2);
  Color get emeraldSoftFg =>
      isDark ? const Color(0xFF34D399) : const Color(0xFF047857);

  Color get amberSoftBg =>
      isDark ? const Color(0xFF302212) : const Color(0xFFFFF4E0);
  Color get amberSoftFg =>
      isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309);

  List<BoxShadow> get cardShadow => isDark
      ? [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ]
      : [
          BoxShadow(
            color: const Color(0xFF1E293B).withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ];

  List<BoxShadow> get dockShadow => isDark
      ? [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.42),
            blurRadius: 28,
            offset: const Offset(0, 10),
          ),
        ]
      : [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.10),
            blurRadius: 28,
            offset: const Offset(0, 8),
          ),
        ];
}

extension MafiosoPaletteX on BuildContext {
  MafiosoPalette get mafioso =>
      MafiosoPalette(Theme.of(this).brightness == Brightness.dark);
}

class MafiosoTheme {
  static SystemUiOverlayStyle overlayStyleFor({required bool isDark}) {
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor:
          isDark ? MafiosoColors.darkBg : MafiosoColors.lightBg,
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
      systemNavigationBarDividerColor: Colors.transparent,
    );
  }

  static const SystemUiOverlayStyle systemOverlayStyle = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: MafiosoColors.darkBg,
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarDividerColor: Colors.transparent,
  );

  static ThemeData buildTheme({bool isDark = true, bool useGoogleFonts = true}) {
    final p = MafiosoPalette(isDark);
    final baseTheme = isDark ? ThemeData.dark() : ThemeData.light();
    final textTheme = (useGoogleFonts
            ? GoogleFonts.cairoTextTheme(baseTheme.textTheme)
            : baseTheme.textTheme.apply(fontFamily: 'Cairo'))
        .apply(
      bodyColor: p.textPrimary,
      displayColor: p.textPrimary,
    );

    final colorScheme = isDark
        ? const ColorScheme.dark(
            primary: MafiosoColors.crimson,
            onPrimary: Colors.white,
            secondary: MafiosoColors.cobalt,
            onSecondary: Colors.white,
            tertiary: MafiosoColors.emerald,
            onTertiary: Colors.white,
            surface: MafiosoColors.darkCard,
            onSurface: MafiosoColors.darkTextPrimary,
            error: MafiosoColors.crimson,
            onError: Colors.white,
          )
        : const ColorScheme.light(
            primary: MafiosoColors.crimson,
            onPrimary: Colors.white,
            secondary: MafiosoColors.cobalt,
            onSecondary: Colors.white,
            tertiary: MafiosoColors.emerald,
            onTertiary: Colors.white,
            surface: MafiosoColors.lightCard,
            onSurface: MafiosoColors.lightTextPrimary,
            error: MafiosoColors.crimson,
            onError: Colors.white,
          );

    return ThemeData(
      useMaterial3: true,
      brightness: isDark ? Brightness.dark : Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: p.bg,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: p.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        systemOverlayStyle: overlayStyleFor(isDark: isDark),
        titleTextStyle: TextStyle(
          fontFamily: useGoogleFonts ? GoogleFonts.cairo().fontFamily : 'Cairo',
          fontSize: 19,
          fontWeight: FontWeight.w800,
          color: p.textPrimary,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.sheet,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: p.textMuted.withValues(alpha: 0.5),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.sheet,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.cardElevated,
        hintStyle: TextStyle(
          fontFamily: useGoogleFonts ? GoogleFonts.cairo().fontFamily : 'Cairo',
          color: p.textMuted,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        labelStyle: TextStyle(
          fontFamily: useGoogleFonts ? GoogleFonts.cairo().fontFamily : 'Cairo',
          color: p.textSecondary,
          fontSize: 13.5,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: MafiosoColors.cobaltBright,
            width: 1.8,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.cardElevated,
        contentTextStyle: TextStyle(
          fontFamily: useGoogleFonts ? GoogleFonts.cairo().fontFamily : 'Cairo',
          color: p.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: p.textMuted.withValues(alpha: 0.14),
        thickness: 1,
        space: 1,
      ),
    );
  }
}
