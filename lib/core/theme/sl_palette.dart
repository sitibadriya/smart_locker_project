import 'package:flutter/material.dart';

/// Palet desain Smart Locker (Figma): light dan dark.
@immutable
class SLPalette extends ThemeExtension<SLPalette> {
  final bool isDark;
  final Color bgTop;
  final Color bgBottom;
  final Color glowA;
  final Color glowB;
  final Color surface; // kartu kaca
  final Color surfaceSolid; // dialog / sheet
  final Color border;
  final Color divider;
  final Color text;
  final Color textDim;
  final Color accent;
  final Color accentSoft;
  final Color gradA;
  final Color gradB;
  final Color ok;
  final Color warn;
  final Color danger;
  final Color shadow;
  final Color field;

  const SLPalette({
    required this.isDark,
    required this.bgTop,
    required this.bgBottom,
    required this.glowA,
    required this.glowB,
    required this.surface,
    required this.surfaceSolid,
    required this.border,
    required this.divider,
    required this.text,
    required this.textDim,
    required this.accent,
    required this.accentSoft,
    required this.gradA,
    required this.gradB,
    required this.ok,
    required this.warn,
    required this.danger,
    required this.shadow,
    required this.field,
  });

  static const SLPalette light = SLPalette(
    isDark: false,
    bgTop: Color(0xFFF9FBFF),
    bgBottom: Color(0xFFEAF2FD),
    glowA: Color(0xFF9ADCEF),
    glowB: Color(0xFF9DB6F4),
    surface: Color(0xD9FFFFFF),
    surfaceSolid: Color(0xFFFFFFFF),
    border: Color(0x14233A8F),
    divider: Color(0x14233A8F),
    text: Color(0xFF1B2475),
    textDim: Color(0xFF6877B0),
    accent: Color(0xFF1F5FD8),
    accentSoft: Color(0x1F1F5FD8),
    gradA: Color(0xFF2A74E6),
    gradB: Color(0xFF1B2A8A),
    ok: Color(0xFF12A37A),
    warn: Color(0xFFC98A12),
    danger: Color(0xFFD13B3B),
    shadow: Color(0x1A2A4BB8),
    field: Color(0xFFFFFFFF),
  );


  /// Palet gelap (Figma dark): navy dalam, kartu kaca putih 8%, aksen biru.
  static const SLPalette dark = SLPalette(
    isDark: true,
    bgTop: Color(0xFF0B1760),
    bgBottom: Color(0xFF050A2E),
    glowA: Color(0xFF2A5BFF),
    glowB: Color(0xFF1E4FD8),
    surface: Color(0x14FFFFFF),
    surfaceSolid: Color(0xFF111D6E),
    border: Color(0x1FFFFFFF),
    divider: Color(0x1AFFFFFF),
    text: Color(0xFFF3F6FF),
    textDim: Color(0xFFA3B4EA),
    accent: Color(0xFF5B97FF),
    accentSoft: Color(0x335B97FF),
    gradA: Color(0xFF2F7BFF),
    gradB: Color(0xFF0B4FD6),
    ok: Color(0xFF4BE0A8),
    warn: Color(0xFFFFC46B),
    danger: Color(0xFFFF8A8A),
    shadow: Color(0x55000000),
    field: Color(0x14FFFFFF),
  );

  LinearGradient get gradient => LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [gradA, gradB],
      );

  @override
  SLPalette copyWith() => this;

  @override
  SLPalette lerp(ThemeExtension<SLPalette>? other, double t) {
    if (other is! SLPalette) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t) ?? b;
    return SLPalette(
      isDark: t < 0.5 ? isDark : other.isDark,
      bgTop: c(bgTop, other.bgTop),
      bgBottom: c(bgBottom, other.bgBottom),
      glowA: c(glowA, other.glowA),
      glowB: c(glowB, other.glowB),
      surface: c(surface, other.surface),
      surfaceSolid: c(surfaceSolid, other.surfaceSolid),
      border: c(border, other.border),
      divider: c(divider, other.divider),
      text: c(text, other.text),
      textDim: c(textDim, other.textDim),
      accent: c(accent, other.accent),
      accentSoft: c(accentSoft, other.accentSoft),
      gradA: c(gradA, other.gradA),
      gradB: c(gradB, other.gradB),
      ok: c(ok, other.ok),
      warn: c(warn, other.warn),
      danger: c(danger, other.danger),
      shadow: c(shadow, other.shadow),
      field: c(field, other.field),
    );
  }
}

extension SLContext on BuildContext {
  SLPalette get sl => Theme.of(this).extension<SLPalette>() ?? SLPalette.light;
}

/// Gaya teks bersama.
extension SLTextStyles on SLPalette {
  TextStyle get h1 => TextStyle(
      fontSize: 28, fontWeight: FontWeight.w800, height: 1.2, color: text);
  TextStyle get h2 => TextStyle(
      fontSize: 20, fontWeight: FontWeight.w800, height: 1.25, color: text);
  TextStyle get title =>
      TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: text);
  TextStyle get body =>
      TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: text);
  TextStyle get label =>
      TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: textDim);
  TextStyle get caption =>
      TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: textDim);
}
