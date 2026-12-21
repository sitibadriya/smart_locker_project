import 'package:flutter/material.dart';

import '../../core/theme/sl_palette.dart';

/// Nomor halaman untuk daftar/tabel (dipakai Riwayat mobile dan web).
///
/// Susunan: tombol sebelumnya, maksimal 5 nomor (jendela bergeser mengikuti
/// halaman aktif), tombol berikutnya. Contoh: halaman 1 -> 1 2 3 4 5,
/// halaman 5 dari 9 -> 3 4 5 6 7.
class SLPager extends StatelessWidget {
  final int page; // mulai dari 1
  final int totalPages;
  final ValueChanged<int> onPage;
  final WrapAlignment alignment;

  const SLPager({
    super.key,
    required this.page,
    required this.totalPages,
    required this.onPage,
    this.alignment = WrapAlignment.center,
  });

  @override
  Widget build(BuildContext context) {
    var first = page - 2;
    if (first < 1) first = 1;
    var last = first + 4;
    if (last > totalPages) {
      last = totalPages;
      first = last - 4 < 1 ? 1 : last - 4;
    }

    return Wrap(
      alignment: alignment,
      spacing: 6,
      runSpacing: 6,
      children: [
        _PageButton(
          icon: Icons.chevron_left_rounded,
          label: 'Halaman sebelumnya',
          enabled: page > 1,
          onTap: () => onPage(page - 1),
        ),
        for (var i = first; i <= last; i++)
          _PageButton(
            text: '$i',
            label: 'Halaman $i',
            selected: i == page,
            onTap: () => onPage(i),
          ),
        _PageButton(
          icon: Icons.chevron_right_rounded,
          label: 'Halaman berikutnya',
          enabled: page < totalPages,
          onTap: () => onPage(page + 1),
        ),
      ],
    );
  }
}

class _PageButton extends StatelessWidget {
  final String? text;
  final IconData? icon;
  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  const _PageButton({
    this.text,
    this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    final fg = selected ? Colors.white : p.text;
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: label,
      child: Opacity(
        opacity: enabled ? 1 : 0.4,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? onTap : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: selected ? p.gradient : null,
              color: selected ? null : p.surfaceSolid,
              borderRadius: BorderRadius.circular(12),
              border: selected ? null : Border.all(color: p.border),
            ),
            child: icon != null
                ? Icon(icon, size: 22, color: fg)
                : Text(
                    text!,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: fg,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
