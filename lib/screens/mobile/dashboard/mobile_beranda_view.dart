import 'package:flutter/material.dart' hide LockState;

import '../../../core/theme/sl_palette.dart';
import '../../../widgets/mobile/mobile_controls.dart';
import '../../../widgets/common/locker_art.dart';
import '../../../widgets/common/sl_device_health.dart';
import '../../../widgets/common/sl_kit.dart';
import '../../../widgets/common/sl_theme_toggle.dart';

/// Tampilan Beranda mobile (murni UI, tanpa akses Firebase).
///
/// Prinsip: satu layar, satu tujuan. Yang utama (status + tombol buka) ada di
/// tengah dan besar; fingerprint, riwayat, dan peringatan dipindah menjadi
/// daftar tautan di bawahnya. Saat HP mendatar (lebar >= 600) tata letak
/// disusun ulang menjadi dua kolom, bukan sekadar diperkecil.
///
/// Status terbuka/tertutup berasal dari sensor pintu (statusPintu); tidak ada
/// hitung mundur kunci di aplikasi.
class MobileBerandaView extends StatelessWidget {
  final String title;
  final List<String> lockerLabels;
  final int selectedIndex;
  final ValueChanged<int> onSelectLocker;

  final LockState state;
  final bool? online;

  /// Kondisi perangkat dari `lastSeen` (null = tidak dinilai) dan alasan
  /// tombol Buka dimatikan (none = boleh ditekan).
  final DeviceStatus? device;
  final UnlockBlock unlockBlock;
  final String deviceName;
  final String? ownerName;

  /// Dipanggil setelah admin mengonfirmasi buka locker (remote unlock).
  final Future<void> Function() onUnlock;
  final bool canUnlock; // false untuk Sarpras (mode pantau)

  final String fingerprintText; // mis. '5 / 5'
  final int? allowedCount;
  final int? deniedCount;

  final VoidCallback? onFingerprint; // null = hanya info (Sarpras)
  final VoidCallback onHistory;

  final int unreadCount;
  final VoidCallback? onBell;
  final VoidCallback? onCardTap;

  const MobileBerandaView({
    super.key,
    this.title = 'Locker',
    required this.lockerLabels,
    required this.selectedIndex,
    required this.onSelectLocker,
    required this.state,
    this.online,
    this.device,
    this.unlockBlock = UnlockBlock.none,
    this.deviceName = 'ESP32',
    this.ownerName,
    required this.onUnlock,
    this.canUnlock = true,
    this.fingerprintText = '-',
    this.allowedCount,
    this.deniedCount,
    this.onFingerprint,
    required this.onHistory,
    this.unreadCount = 0,
    this.onBell,
    this.onCardTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    final id = lockerLabels[selectedIndex];
    final open = state == LockState.open;

    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 600;
      final artH = (wide ? c.maxHeight * 0.50 : c.maxHeight * 0.26)
          .clamp(110.0, 210.0)
          .toDouble();

      final topBar = Row(
        children: [
          Expanded(
            child: SizedBox(
              height: kMobileTap,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: lockerLabels.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, i) => MobileChip(
                  label: lockerLabels[i],
                  selected: i == selectedIndex,
                  onTap: () => onSelectLocker(i),
                ),
              ),
            ),
          ),
          if (onBell != null) _Bell(unread: unreadCount, onTap: onBell!),
          const SLThemeToggle(),
        ],
      );

      final header = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$title $id', maxLines: 2, style: p.h1),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              MobileLockPill(state),
              if (device != null && device!.hasHeartbeat)
                SLDeviceBadge(
                  status: device!,
                  name: deviceName,
                  onlineColor: p.okAA,
                  warnColor: p.warnAA,
                  dangerColor: p.dangerAA,
                )
              else if (online != null)
                _OnlineBadge(online: online!, name: deviceName),
            ],
          ),
        ],
      );

      // Ilustrasi hanya visual status, bukan navigasi ke menu Locker.
      final art = Column(
        children: [
          Center(child: LockerArt(open: open, height: artH)),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.person_outline_rounded, size: 18, color: p.dimAA),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  ownerName ?? 'Belum ada pemilik',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: p.label.copyWith(color: p.dimAA, fontSize: 14),
                ),
              ),
            ],
          ),
        ],
      );

      final Widget control;
      if (!canUnlock) {
        control = const MobileInfoPanel(
          icon: Icons.visibility_outlined,
          title: 'Mode pantau',
          subtitle: 'Akun ini hanya dapat melihat status locker.',
        );
      } else if (open) {
        control = MobileInfoPanel(
          icon: Icons.lock_open_rounded,
          color: p.okAA,
          title: 'Pintu sedang terbuka',
          subtitle: 'Tutup pintu untuk mengunci otomatis.',
        );
      } else if (unlockBlock != UnlockBlock.none) {
        final tone = unlockBlock.tone;
        control = MobileInfoPanel(
          icon: unlockBlock.icon,
          color: tone == NoticeTone.danger
              ? p.dangerAA
              : (tone == NoticeTone.warn ? p.warnAA : null),
          title: unlockBlock.title,
          subtitle: unlockBlock.subtitle(
              device ?? const DeviceStatus(health: DeviceHealth.unknown)),
        );
      } else {
        control = MobileUnlockButton(onPressed: onUnlock);
      }

      final links = MobileLinkList(items: [
        MobileLinkItem(
          icon: Icons.fingerprint_rounded,
          title: 'Fingerprint',
          value: fingerprintText,
          onTap: onFingerprint,
        ),
        MobileLinkItem(
          icon: Icons.history_rounded,
          title: 'Riwayat',
          value: allowedCount == null ? '-' : '$allowedCount diizinkan',
          onTap: onHistory,
        ),
        MobileLinkItem(
          icon: (deniedCount ?? 0) > 0
              ? Icons.gpp_maybe_outlined
              : Icons.notifications_none_rounded,
          title: 'Peringatan',
          value: deniedCount == null ? '-' : '$deniedCount ditolak',
          color: (deniedCount ?? 0) > 0 ? p.dangerAA : null,
          onTap: onBell ?? onHistory,
        ),
      ]);

      if (wide) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          children: [
            topBar,
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [header, const SizedBox(height: 10), art],
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: Column(
                    children: [
                      control,
                      const SizedBox(height: 24),
                      links,
                    ],
                  ),
                ),
              ],
            ),
          ],
        );
      }

      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          topBar,
          const SizedBox(height: 14),
          header,
          const SizedBox(height: 12),
          art,
          const SizedBox(height: 20),
          control,
          const SizedBox(height: 28),
          links,
        ],
      );
    });
  }
}

class _OnlineBadge extends StatelessWidget {
  final bool online;
  final String name;
  const _OnlineBadge({required this.online, required this.name});

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    final c = online ? p.okAA : p.dangerAA;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(online ? Icons.wifi_rounded : Icons.wifi_off_rounded,
            size: 17, color: c),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            online ? 'Online · $name' : 'Offline · $name',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: p.caption
                .copyWith(color: c, fontWeight: FontWeight.w700, fontSize: 13),
          ),
        ),
      ],
    );
  }
}

class _Bell extends StatelessWidget {
  final int unread;
  final VoidCallback onTap;
  const _Bell({required this.unread, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return Semantics(
      button: true,
      label: unread > 0 ? 'Notifikasi, $unread belum dibaca' : 'Notifikasi',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 60,
          height: 52,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: kMobileTap,
                height: kMobileTap,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.surfaceSolid,
                  border: Border.all(color: p.border),
                ),
                child: Icon(Icons.notifications_none_rounded,
                    size: 24, color: p.text),
              ),
              if (unread > 0)
                Positioned(
                  top: 0,
                  right: 4,
                  child: Container(
                    constraints:
                        const BoxConstraints(minWidth: 20, minHeight: 20),
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.dangerAA,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: p.surfaceSolid, width: 2),
                    ),
                    child: Text(
                      unread > 9 ? '9+' : '$unread',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
