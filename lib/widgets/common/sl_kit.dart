import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/theme/sl_palette.dart';
import 'sl_theme_toggle.dart';

/// Status pintu dari sensor pintu (field `statusPintu`: TERBUKA / TERTUTUP).
/// Tidak ada hitungan waktu di aplikasi: terkunci mengikuti sensor.
/// `unknown` = nilai kosong / di luar TERBUKA-TERTUTUP, atau perangkat offline.
enum LockState { locked, open, unknown }

extension LockStateX on LockState {
  String get label {
    switch (this) {
      case LockState.open:
        return 'Terbuka';
      case LockState.unknown:
        return 'Tidak diketahui';
      case LockState.locked:
        return 'Tertutup';
    }
  }

  static LockState fromStatus(dynamic v) {
    switch ((v ?? '').toString().trim().toUpperCase()) {
      case 'TERBUKA':
        return LockState.open;
      case 'TERTUTUP':
        return LockState.locked;
      default:
        return LockState.unknown;
    }
  }
}

String slDateTime(DateTime t) {
  const bulan = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];
  final hh = t.hour.toString().padLeft(2, '0');
  final mm = t.minute.toString().padLeft(2, '0');
  return '${t.day} ${bulan[t.month - 1]} · $hh:$mm';
}

/// Kartu kaca (putih transparan + bayangan lembut).
class SLGlass extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double radius;
  final VoidCallback? onTap;
  final Color? color;

  const SLGlass({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.radius = 24,
    this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    final r = BorderRadius.circular(radius);
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: color ?? p.surface,
        borderRadius: r,
        border: Border.all(color: p.border),
        boxShadow: [
          BoxShadow(
              color: p.shadow, blurRadius: 24, offset: const Offset(0, 10)),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: onTap == null
            ? Padding(padding: padding, child: child)
            : InkWell(
                borderRadius: r,
                onTap: onTap,
                child: Padding(padding: padding, child: child),
              ),
      ),
    );
  }
}

/// Tombol utama bergradasi biru.
class SLPrimaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool loading;
  final double height;

  const SLPrimaryButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.loading = false,
    this.height = 54,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    final enabled = onPressed != null && !loading;
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          gradient: p.gradient,
          borderRadius: BorderRadius.circular(height / 2.6),
          boxShadow: [
            BoxShadow(
              color: p.gradA.withAlpha(80),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(height / 2.6),
            onTap: enabled ? onPressed : null,
            child: Center(
              child: loading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.4, color: Colors.white),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          Icon(icon, color: Colors.white, size: 20),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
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

/// Tombol sekunder (putih, garis tipis). [color] untuk teks (mis. merah).
class SLGhostButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final Color? color;
  final double height;

  const SLGhostButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.color,
    this.height = 54,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    final c = color ?? p.accent;
    return Opacity(
      opacity: onPressed == null ? 0.55 : 1,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: p.surfaceSolid,
          borderRadius: BorderRadius.circular(height / 2.6),
          border: Border.all(color: p.border),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(height / 2.6),
            onTap: onPressed,
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, color: c, size: 20),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    label,
                    style: TextStyle(
                        color: c, fontSize: 15, fontWeight: FontWeight.w800),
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

/// Lencana kecil (Tertutup, Aktif, Ditolak, ...).
class SLPill extends StatelessWidget {
  final String text;
  final Color? color;
  const SLPill(this.text, {super.key, this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.sl.accent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: c.withAlpha(30),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w800),
      ),
    );
  }
}

/// Ikon dalam lingkaran lembut.
class SLIconCircle extends StatelessWidget {
  final IconData icon;
  final Color? color;
  final double size;
  const SLIconCircle(this.icon, {super.key, this.color, this.size = 44});

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.sl.accent;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: c.withAlpha(30)),
      child: Icon(icon, color: c, size: size * 0.5),
    );
  }
}

/// Judul halaman (tab utama) + keterangan kecil + aksi di kanan.
class SLHeader extends StatelessWidget {
  final String title;
  final String? caption;
  final Widget? trailing;
  final VoidCallback? onBack;

  /// Tampilkan tombol bulan/matahari di sisi kanan header (mobile).
  final bool showThemeToggle;

  const SLHeader({
    super.key,
    required this.title,
    this.caption,
    this.trailing,
    this.onBack,
    this.showThemeToggle = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (onBack != null) ...[
          Semantics(
            button: true,
            label: 'Kembali',
            child: GestureDetector(
              onTap: onBack,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.surfaceSolid,
                  border: Border.all(color: p.border),
                ),
                child: Icon(Icons.arrow_back_rounded, color: p.text, size: 22),
              ),
            ),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: p.h1),
              if (caption != null) ...[
                const SizedBox(height: 2),
                Text(caption!, style: p.caption),
              ],
            ],
          ),
        ),
        if (trailing != null) trailing!,
        if (showThemeToggle) ...[
          const SizedBox(width: 10),
          const SLThemeToggle(),
        ],
      ],
    );
  }
}

class SLEmpty extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  const SLEmpty({super.key, required this.icon, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return SLGlass(
      padding: const EdgeInsets.all(28),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            Icon(icon, size: 44, color: p.textDim),
            const SizedBox(height: 12),
            Text(title, style: p.title, textAlign: TextAlign.center),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(subtitle!, style: p.caption, textAlign: TextAlign.center),
            ],
          ],
        ),
      ),
    );
  }
}

/// Chip pilihan (L01 / L02, Semua / Diizinkan / Ditolak).
class SLChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const SLChip({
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
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: selected ? p.gradient : null,
            color: selected ? null : p.surfaceSolid,
            borderRadius: BorderRadius.circular(22),
            border: selected ? null : Border.all(color: p.border),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: selected ? Colors.white : p.text,
            ),
          ),
        ),
      ),
    );
  }
}

/// Dekorasi kolom isian.
InputDecoration slInput(
  BuildContext context, {
  String? hint,
  String? label,
  IconData? icon,
  Widget? suffix,
}) {
  final p = context.sl;
  return InputDecoration(
    hintText: hint,
    labelText: label,
    prefixIcon: icon == null ? null : Icon(icon, color: p.textDim),
    suffixIcon: suffix,
  );
}

/// Kartu angka ringkas (ikon, angka, judul).
class SLStat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String title;
  final Color? color;
  final VoidCallback? onTap;
  const SLStat({
    super.key,
    required this.icon,
    required this.value,
    required this.title,
    this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return SLGlass(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SLIconCircle(icon, color: color, size: 38),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              softWrap: false,
              style: p.h2.copyWith(fontSize: 24),
            ),
          ),
          const SizedBox(height: 2),
          Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: p.caption),
        ],
      ),
    );
  }
}

class SLProgress extends StatelessWidget {
  final double value;
  final Color? color;
  const SLProgress({super.key, required this.value, this.color});

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        minHeight: 7,
        backgroundColor: p.accent.withAlpha(30),
        valueColor: AlwaysStoppedAnimation(color ?? p.accent),
      ),
    );
  }
}

/// Baris "label ... nilai" untuk tabel informasi.
class SLInfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  const SLInfoRow(this.label, this.value, {super.key, this.valueColor});

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        children: [
          Text(label, style: p.label),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: p.body.copyWith(
                  fontWeight: FontWeight.w800, color: valueColor ?? p.text),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// Widget data kecil (hanya MEMBACA Firestore, koleksi sama seperti sebelumnya)
// ============================================================

/// Nama santri dari dokumen `santri/{id}` (cadangan: ID).
class SLOwnerName extends StatelessWidget {
  final String santriId;
  final TextStyle? style;
  final String prefix;
  const SLOwnerName({
    super.key,
    required this.santriId,
    this.style,
    this.prefix = '',
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream:
          FirebaseFirestore.instance.collection('santri').doc(santriId).snapshots(),
      builder: (context, snap) {
        var nama = santriId;
        final n = (snap.data?.data()?['nama'] ?? '').toString().trim();
        if (n.isNotEmpty) nama = n;
        return Text(
          '$prefix$nama',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style ?? context.sl.body,
        );
      },
    );
  }
}

/// Jumlah fingerprint aktif milik santri (realtime).
class SLFingerprintCount extends StatelessWidget {
  final String idSantri;
  final Widget Function(BuildContext context, int count) builder;
  const SLFingerprintCount({
    super.key,
    required this.idSantri,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('fingerprint-mapping')
          .where('idSantri', isEqualTo: idSantri)
          .where('statusAktif', isEqualTo: true)
          .snapshots(),
      builder: (context, snap) =>
          builder(context, snap.hasData ? snap.data!.docs.length : 0),
    );
  }
}

/// ID locker yang sedang dipakai santri (activeSantriId), '-' jika tidak ada.
class SLSantriLocker extends StatelessWidget {
  final String idSantri;
  final Widget Function(BuildContext context, String lockerId) builder;
  const SLSantriLocker({
    super.key,
    required this.idSantri,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('locker-config')
          .where('activeSantriId', isEqualTo: idSantri)
          .snapshots(),
      builder: (context, snap) {
        final has = snap.hasData && snap.data!.docs.isNotEmpty;
        return builder(context, has ? snap.data!.docs.first.id : '-');
      },
    );
  }
}

/// Tombol + bulat (tambah locker / santri).
class SLFab extends StatelessWidget {
  final VoidCallback onPressed;
  final String tooltip;
  const SLFab({super.key, required this.onPressed, required this.tooltip});

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onPressed,
        child: Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: p.gradient,
            boxShadow: [
              BoxShadow(
                  color: p.gradA.withAlpha(100),
                  blurRadius: 18,
                  offset: const Offset(0, 8)),
            ],
          ),
          child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
        ),
      ),
    );
  }
}
