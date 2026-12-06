import 'package:flutter/material.dart' hide LockState;

import '../../core/theme/sl_palette.dart';
import '../common/sl_kit.dart';

/// Warna teks khusus mobile yang lolos kontras WCAG AA (>= 4,5:1) di mode
/// terang. Palet bersama (dipakai web) tidak diubah; mode gelap sudah lulus.
extension MobileA11y on SLPalette {
  Color get dimAA => isDark ? textDim : const Color(0xFF4F5E96);
  Color get okAA => isDark ? ok : const Color(0xFF0B7A5A);
  Color get warnAA => isDark ? warn : const Color(0xFF8F5F00);
  Color get dangerAA => isDark ? danger : const Color(0xFFB42A2A);
}

/// Target sentuh minimum untuk kontrol mobile.
const double kMobileTap = 48;

/// Chip pilihan locker. Tinggi 48, dan pilihan aktif ditandai ikon centang
/// (bukan hanya warna).
class MobileChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const MobileChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: kMobileTap,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            gradient: selected ? p.gradient : null,
            color: selected ? null : p.surfaceSolid,
            borderRadius: BorderRadius.circular(24),
            border: selected ? null : Border.all(color: p.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                const Icon(Icons.check_rounded, size: 18, color: Colors.white),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: selected ? Colors.white : p.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Status pintu: ikon + tulisan + warna (informasi tidak hanya lewat warna).
class MobileLockPill extends StatelessWidget {
  final LockState state;
  const MobileLockPill(this.state, {super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    final open = state == LockState.open;
    final unknown = state == LockState.unknown;
    final c = open ? p.okAA : (unknown ? p.dimAA : p.accent);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: c.withAlpha(30),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
              open
                  ? Icons.lock_open_rounded
                  : (unknown
                      ? Icons.help_outline_rounded
                      : Icons.lock_rounded),
              size: 15,
              color: c),
          const SizedBox(width: 5),
          Text(
            state.label,
            style: TextStyle(
                color: c, fontSize: 13, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

/// Tombol utama "Buka Locker": besar, lebar penuh, satu tujuan.
/// Selama perintah diproses tombol menampilkan "Mengirim..." dan tidak bisa
/// ditekan lagi (tidak hanya berubah warna).
class MobileUnlockButton extends StatefulWidget {
  final Future<void> Function() onPressed;
  final String label;
  const MobileUnlockButton({
    super.key,
    required this.onPressed,
    this.label = 'Buka Locker',
  });

  @override
  State<MobileUnlockButton> createState() => _MobileUnlockButtonState();
}

class _MobileUnlockButtonState extends State<MobileUnlockButton> {
  bool _busy = false;

  Future<void> _tap() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.onPressed();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    final r = BorderRadius.circular(24);
    return Semantics(
      button: true,
      enabled: !_busy,
      label: _busy ? 'Mengirim perintah buka' : widget.label,
      child: Material(
        type: MaterialType.transparency,
        child: Ink(
          decoration: BoxDecoration(
            gradient: _busy
                ? LinearGradient(colors: [
                    p.gradA.withAlpha(150),
                    p.gradB.withAlpha(150),
                  ])
                : p.gradient,
            borderRadius: r,
            boxShadow: [
              BoxShadow(
                color: p.gradA.withAlpha(_busy ? 40 : 90),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: InkWell(
            borderRadius: r,
            onTap: _busy ? null : _tap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 72),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (_busy)
                      const SizedBox(
                        width: 26,
                        height: 26,
                        child: CircularProgressIndicator(
                            strokeWidth: 3, color: Colors.white),
                      )
                    else
                      const Icon(Icons.lock_open_rounded,
                          size: 30, color: Colors.white),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        _busy ? 'Mengirim perintah...' : widget.label,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pengganti tombol saat tidak ada aksi buka (pintu sudah terbuka / mode
/// pantau): menjelaskan keadaan dengan ikon dan tulisan.
class MobileInfoPanel extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color? color;
  const MobileInfoPanel({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    final c = color ?? p.accent;
    return SLGlass(
      radius: 24,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Row(
          children: [
            SLIconCircle(icon, color: c, size: 48),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: p.title.copyWith(fontSize: 17)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: p.caption
                          .copyWith(color: p.dimAA, fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MobileLinkItem {
  final IconData icon;
  final String title;
  final String value;
  final Color? color;
  final VoidCallback? onTap;
  const MobileLinkItem({
    required this.icon,
    required this.title,
    required this.value,
    this.color,
    this.onTap,
  });
}

/// Daftar tautan ringkas (satu kartu, baris setinggi >= 56, seluruh baris
/// bisa disentuh). Menggantikan deretan kartu kecil setara.
class MobileLinkList extends StatelessWidget {
  final List<MobileLinkItem> items;
  const MobileLinkList({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return SLGlass(
      radius: 24,
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Column(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) Divider(height: 1, thickness: 1, color: p.divider),
              _LinkRow(item: items[i]),
            ],
          ],
        ),
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  final MobileLinkItem item;
  const _LinkRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    final c = item.color ?? p.accent;
    return Semantics(
      button: item.onTap != null,
      label: '${item.title}, ${item.value}',
      excludeSemantics: true,
      child: InkWell(
        onTap: item.onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Icon(item.icon, size: 24, color: c),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(item.title,
                      style: p.title.copyWith(fontSize: 15.5)),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    item.value,
                    maxLines: 2,
                    textAlign: TextAlign.end,
                    overflow: TextOverflow.ellipsis,
                    style: p.label.copyWith(
                      color: item.color ?? p.dimAA,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (item.onTap != null) ...[
                  const SizedBox(width: 4),
                  Icon(Icons.chevron_right_rounded, color: p.dimAA),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
