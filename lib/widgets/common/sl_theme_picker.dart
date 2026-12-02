import 'package:flutter/material.dart';

import '../../core/theme/sl_palette.dart';
import '../../core/theme/theme_controller.dart';
import 'sl_kit.dart';

/// Pilihan tema: Terang / Gelap / Ikuti perangkat (disimpan lokal oleh
/// ThemeController, tidak menyentuh Firebase).
class SLThemePicker extends StatelessWidget {
  const SLThemePicker({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return ListenableBuilder(
      listenable: ThemeController.instance,
      builder: (context, _) {
        final mode = ThemeController.instance.mode;
        Widget chip(String label, ThemeMode m) => SLChip(
              label: label,
              selected: mode == m,
              onTap: () => ThemeController.instance.setMode(m),
            );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tema', style: p.title),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                chip('Terang', ThemeMode.light),
                chip('Gelap', ThemeMode.dark),
                chip('Ikuti perangkat', ThemeMode.system),
              ],
            ),
          ],
        );
      },
    );
  }
}
