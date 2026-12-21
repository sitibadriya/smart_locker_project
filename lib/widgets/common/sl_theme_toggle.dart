import 'package:flutter/material.dart';

import '../../core/theme/sl_palette.dart';
import '../../core/theme/theme_controller.dart';

/// Tombol bulat di header: ikon bulan saat tampilan terang (ketuk -> gelap),
/// ikon matahari saat tampilan gelap (ketuk -> terang).
///
/// Ikon mengikuti tampilan yang sedang dipakai, jadi tetap benar ketika
/// pilihan tema adalah "Ikuti perangkat". Pilihan disimpan lokal oleh
/// [ThemeController] (tidak menyentuh Firebase). Pilihan "Ikuti perangkat"
/// tetap ada di halaman Akun (SLThemePicker).
class SLThemeToggle extends StatelessWidget {
  const SLThemeToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final label = isDark ? 'Ganti ke tampilan terang' : 'Ganti ke tampilan gelap';

    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => ThemeController.instance
            .setMode(isDark ? ThemeMode.light : ThemeMode.dark),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: p.surfaceSolid,
            border: Border.all(color: p.border),
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (child, animation) => RotationTransition(
              turns: Tween<double>(begin: 0.75, end: 1.0).animate(animation),
              child: FadeTransition(opacity: animation, child: child),
            ),
            child: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              key: ValueKey<bool>(isDark),
              size: 22,
              color: p.text,
            ),
          ),
        ),
      ),
    );
  }
}
