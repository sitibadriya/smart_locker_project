import 'package:flutter/material.dart' hide LockState;

import '../../core/theme/sl_palette.dart';
import 'sl_kit.dart';

/// Tabel bergaya kartu kaca untuk tampilan web.
/// [flex] menentukan lebar relatif tiap kolom.
///
/// Responsif: bila lebar tersedia kurang dari [compactBelow] (layar HP),
/// tabel berganti menjadi daftar kartu. Kolom pertama menjadi judul kartu,
/// kolom lain tampil sebagai pasangan "label: nilai". Isi sel tidak berubah,
/// jadi semua halaman yang memakai SLTable ikut responsif.
class SLTable extends StatelessWidget {
  final List<String> headers;
  final List<int> flex;
  final List<List<Widget>> rows;
  final Widget? empty;
  final double compactBelow;

  const SLTable({
    super.key,
    required this.headers,
    required this.flex,
    required this.rows,
    this.empty,
    this.compactBelow = 640,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      return c.maxWidth < compactBelow
          ? _buildCards(context)
          : _buildTable(context);
    });
  }

  Widget _buildCards(BuildContext context) {
    final p = context.sl;
    if (rows.isEmpty) {
      return SLGlass(
        padding: const EdgeInsets.all(24),
        child: empty ?? Text('Belum ada data', style: p.label),
      );
    }
    return Column(
      children: [
        for (final r in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SLGlass(
              radius: 20,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (r.isNotEmpty)
                    Align(alignment: Alignment.centerLeft, child: r.first),
                  if (r.length > 1) const SizedBox(height: 6),
                  for (var i = 1; i < r.length; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 108,
                            child: Text(
                              i < headers.length ? headers[i] : '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: p.caption,
                            ),
                          ),
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: r[i],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildTable(BuildContext context) {
    final p = context.sl;
    return SLGlass(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                for (var i = 0; i < headers.length; i++)
                  Expanded(
                    flex: flex[i],
                    child: Text(headers[i], style: p.caption),
                  ),
              ],
            ),
          ),
          Divider(height: 1, color: p.divider),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.all(28),
              child: empty ?? Text('Belum ada data', style: p.label),
            ),
          for (final r in rows) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  for (var i = 0; i < r.length; i++)
                    Expanded(
                      flex: flex[i],
                      child: Align(alignment: Alignment.centerLeft, child: r[i]),
                    ),
                ],
              ),
            ),
            Divider(height: 1, color: p.divider),
          ],
        ],
      ),
    );
  }
}

/// Teks sel tabel (satu baris, elipsis).
class SLCell extends StatelessWidget {
  final String text;
  final bool strong;
  final Color? color;
  const SLCell(this.text, {super.key, this.strong = false, this.color});

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: p.body.copyWith(
        fontWeight: strong ? FontWeight.w800 : FontWeight.w500,
        color: color ?? p.text,
      ),
    );
  }
}

/// Bungkus halaman web: lebar maksimum + padding (lebih rapat di layar HP).
class WebPage extends StatelessWidget {
  final List<Widget> children;
  final ScrollController? controller;
  const WebPage({super.key, required this.children, this.controller});

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 600;
    final side = narrow ? 14.0 : 28.0;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: ListView(
          controller: controller,
          padding: EdgeInsets.fromLTRB(side, 8, side, 32),
          children: children,
        ),
      ),
    );
  }
}

/// Baris kartu angka: 4 kolom di layar lebar, 2 kolom di layar sempit.
class WebStatRow extends StatelessWidget {
  final List<Widget> stats;
  const WebStatRow({super.key, required this.stats});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth >= 760 ? stats.length : 2;
      const gap = 14.0;
      final w = (c.maxWidth - gap * (cols - 1)) / cols;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [for (final s in stats) SizedBox(width: w, child: s)],
      );
    });
  }
}
