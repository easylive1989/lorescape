import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// 由 [tokens] 組出 App 的 [ThemeData]。文字一律 Noto Sans TC；時間與數字
/// 用 [numeralStyle]。
ThemeData buildLorescapeTheme({
  required LorescapeTokens tokens,
  required Brightness brightness,
}) {
  final colorScheme =
      ColorScheme.fromSeed(
        seedColor: tokens.clay,
        brightness: brightness,
      ).copyWith(
        primary: tokens.clay,
        onPrimary: tokens.onClay,
        primaryContainer: tokens.clayTint,
        onPrimaryContainer: tokens.clayDeep,
        secondary: tokens.ink2,
        onSecondary: tokens.paper,
        secondaryContainer: tokens.paperSunk,
        onSecondaryContainer: tokens.ink,
        tertiary: tokens.clayDeep,
        onTertiary: tokens.onClay,
        tertiaryContainer: tokens.clayTint,
        onTertiaryContainer: tokens.clayDeep,
        surface: tokens.paper,
        onSurface: tokens.ink,
        onSurfaceVariant: tokens.ink2,
        surfaceContainerLow: tokens.paperRaised,
        surfaceContainerHighest: tokens.paperSunk,
        outline: tokens.lineStrong,
        outlineVariant: tokens.line,
      );

  TextStyle headline(double size, {FontWeight weight = FontWeight.w700}) {
    return GoogleFonts.notoSansTc(
      fontSize: size,
      fontWeight: weight,
      color: tokens.ink,
    );
  }

  final textTheme = TextTheme(
    displayLarge: headline(34).copyWith(letterSpacing: 1, height: 1.1),
    displayMedium: headline(28),
    displaySmall: headline(24),
    headlineMedium: headline(20),
    titleLarge: headline(18).copyWith(letterSpacing: 0.5),
    titleMedium: GoogleFonts.notoSansTc(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      color: tokens.ink,
    ),
    bodyLarge: GoogleFonts.notoSansTc(
      fontSize: 16,
      height: 1.5,
      color: tokens.ink,
    ),
    bodyMedium: GoogleFonts.notoSansTc(
      fontSize: 14,
      height: 1.5,
      color: tokens.ink2,
    ),
    bodySmall: GoogleFonts.notoSansTc(fontSize: 13, color: tokens.ink3),
    labelLarge: GoogleFonts.notoSansTc(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      color: tokens.ink,
    ),
    labelSmall: GoogleFonts.notoSansTc(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.8,
      color: tokens.ink3,
    ),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: tokens.paper,
    textTheme: textTheme,
    extensions: [tokens],
    appBarTheme: AppBarTheme(
      backgroundColor: tokens.paper,
      foregroundColor: tokens.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: headline(18).copyWith(letterSpacing: 0.5),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: tokens.paperRaised,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.rLg),
        side: BorderSide(color: tokens.line),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: tokens.clay,
        foregroundColor: tokens.onClay,
        elevation: 0,
        minimumSize: const Size.fromHeight(52),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(34)),
        textStyle: GoogleFonts.notoSansTc(
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: tokens.ink,
        backgroundColor: tokens.paperRaised,
        minimumSize: const Size.fromHeight(52),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        side: BorderSide(color: tokens.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(34)),
        textStyle: GoogleFonts.notoSansTc(
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: tokens.clay),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: tokens.clay,
      foregroundColor: tokens.onClay,
      elevation: 0,
      shape: const CircleBorder(),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: tokens.paperRaised,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      hintStyle: GoogleFonts.notoSansTc(color: tokens.ink3),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(tokens.rMd),
        borderSide: BorderSide(color: tokens.lineStrong),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(tokens.rMd),
        borderSide: BorderSide(color: tokens.lineStrong),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(tokens.rMd),
        borderSide: BorderSide(color: tokens.clay, width: 1.5),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: tokens.paperSunk,
      side: BorderSide(color: tokens.line),
      labelStyle: GoogleFonts.notoSansTc(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: tokens.ink,
      ),
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      insetPadding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      elevation: 0,
      backgroundColor: tokens.ink,
      actionTextColor: tokens.paper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.rXl),
      ),
      contentTextStyle: GoogleFonts.notoSansTc(
        fontSize: 15,
        height: 1.5,
        fontWeight: FontWeight.w600,
        color: tokens.paper,
      ),
    ),
    dividerTheme: DividerThemeData(color: tokens.line, thickness: 1, space: 1),
    dialogTheme: DialogThemeData(
      backgroundColor: tokens.paper,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.rXl),
      ),
      titleTextStyle: headline(21),
      contentTextStyle: GoogleFonts.notoSansTc(
        fontSize: 15,
        height: 1.6,
        color: tokens.ink2,
      ),
    ),
  );
}

/// 時間、日期這類數字用的字體：等寬數字，時間軸上才會上下對齊。
TextStyle numeralStyle({
  required double fontSize,
  required Color color,
  FontWeight fontWeight = FontWeight.w500,
}) =>
    GoogleFonts.figtree(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    ).copyWith(
      // Figtree 沒有中文，「公尺」這類單位跟著內文字體走。
      fontFamilyFallback: [
        GoogleFonts.notoSansTc(fontWeight: fontWeight).fontFamily!,
      ],
    );
