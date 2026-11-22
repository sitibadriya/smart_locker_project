import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'sl_palette.dart';

class SLTheme {
  SLTheme._();

  static ThemeData get light => _build(SLPalette.light, Brightness.light);
  static ThemeData get dark => _build(SLPalette.dark, Brightness.dark);

  static ThemeData _build(SLPalette p, Brightness brightness) {
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: p.accent,
        brightness: brightness,
        surface: p.surfaceSolid,
      ),
    );
    return base.copyWith(
      scaffoldBackgroundColor: p.bgBottom,
      extensions: [p],
      textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
        bodyColor: p.text,
        displayColor: p.text,
      ),
      iconTheme: IconThemeData(color: p.text),
      dividerColor: p.divider,
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.isDark ? p.surfaceSolid : p.gradB,
        contentTextStyle: const TextStyle(
            color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.surfaceSolid,
        surfaceTintColor: Colors.transparent,
        textStyle: p.body,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.field,
        hintStyle: p.label,
        labelStyle: p.label,
        prefixIconColor: p.textDim,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: p.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: p.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: p.accent, width: 1.6),
        ),
      ),
    );
  }
}
