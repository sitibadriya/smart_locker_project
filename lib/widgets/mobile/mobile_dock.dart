import 'package:flutter/material.dart';
import '../../core/theme/sl_palette.dart';
import 'mobile_controls.dart';

class MobileDockItem {
  final IconData icon;
  final String label;
  const MobileDockItem(this.icon, this.label);
}

/// Dock bawah: kapsul putih dengan ikon + tulisan (sesuai Figma).
/// Admin/Pembina: 5 item; Sarpras: tanpa item Santri.
class MobileDock extends StatelessWidget {
  final List<MobileDockItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  const MobileDock({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  static List<MobileDockItem> defaultItems({bool withSantri = true}) => [
        const MobileDockItem(Icons.home_outlined, 'Beranda'),
        const MobileDockItem(Icons.meeting_room_outlined, 'Locker'),
        if (withSantri) const MobileDockItem(Icons.groups_outlined, 'Santri'),
        const MobileDockItem(Icons.history_rounded, 'Riwayat'),
        const MobileDockItem(Icons.person_outline_rounded, 'Akun'),
      ];

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Container(
          // Tinggi minimum (bukan tetap) agar tidak overflow saat font diperbesar.
          constraints: const BoxConstraints(minHeight: 68),
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: p.surfaceSolid,
            borderRadius: BorderRadius.circular(34),
            border: Border.all(color: p.border),
            boxShadow: [
              BoxShadow(
                  color: p.shadow, blurRadius: 26, offset: const Offset(0, 10)),
            ],
          ),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: _DockButton(
                    item: items[i],
                    selected: i == currentIndex,
                    onTap: () => onTap(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Navigasi samping untuk layar lebar / HP mendatar (lebar >= 600).
/// Saat mendatar ruang tegak sempit, jadi navigasi pindah ke sisi kiri
/// (pengayaan navigasi adaptif). Isi dan perilaku item sama dengan dock.
class MobileRail extends StatelessWidget {
  final List<MobileDockItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  const MobileRail({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      child: Container(
        width: 84,
        decoration: BoxDecoration(
          color: p.surfaceSolid,
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: p.border),
          boxShadow: [
            BoxShadow(
                color: p.shadow, blurRadius: 26, offset: const Offset(0, 10)),
          ],
        ),
        child: LayoutBuilder(
          builder: (context, c) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: c.maxHeight - 16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < items.length; i++)
                    SizedBox(
                      height: 64,
                      width: 84,
                      child: _DockButton(
                        item: items[i],
                        selected: i == currentIndex,
                        onTap: () => onTap(i),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DockButton extends StatelessWidget {
  final MobileDockItem item;
  final bool selected;
  final VoidCallback onTap;
  const _DockButton(
      {required this.item, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    final color = selected ? p.accent : p.dimAA;
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        // heightFactor: 1 supaya tinggi mengikuti isi (tidak melebar penuh).
        child: Center(
          heightFactor: 1,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? p.accentSoft : Colors.transparent,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(item.icon, size: 22, color: color),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    item.label,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
