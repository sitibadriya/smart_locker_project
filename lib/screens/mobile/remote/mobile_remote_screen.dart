import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide LockState;

import '../../../core/theme/sl_palette.dart';
import '../../../models/santri.dart';
import '../../../widgets/sl/locker_art.dart';
import '../../../widgets/sl/sl_actions.dart';
import '../../../widgets/sl/sl_kit.dart';
import '../../fingerprint_enrollment_screen.dart';
import '../akun/mobile_account_sheet.dart';

/// Layar utama mobile = "remote" locker untuk kerja di lapangan.
/// Satu layar: pilih locker, lihat status (dari sensor pintu), tekan BUKA.
/// Dua aksi cadangan: daftarkan fingerprint dan reset pemilik.
/// Data: locker-config (statusPintu, activeSantriId) + santri, dibaca realtime.
class MobileRemoteScreen extends StatefulWidget {
  /// false untuk Sarpras (mode pantau): tanpa tombol apa pun.
  final bool canControl;
  final Future<void> Function(String idLocker)? onUnlock;
  final int unreadCount;
  final VoidCallback onAlert;
  final String userName;
  final String? userEmail;
  final String roleLabel;
  final Future<void> Function()? onLogout;

  const MobileRemoteScreen({
    super.key,
    required this.canControl,
    required this.onUnlock,
    required this.unreadCount,
    required this.onAlert,
    required this.userName,
    required this.userEmail,
    required this.roleLabel,
    required this.onLogout,
  });

  @override
  State<MobileRemoteScreen> createState() => _MobileRemoteScreenState();
}

class _MobileRemoteScreenState extends State<MobileRemoteScreen> {
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _lockers =
      FirebaseFirestore.instance.collection('locker-config').snapshots();
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _santri =
      FirebaseFirestore.instance.collection('santri').snapshots();

  int _selected = 0;

  Santri? _ownerOf(
    String lockerId,
    Map<String, dynamic> data,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> santriDocs,
  ) {
    final activeId = (data['activeSantriId'] ?? '').toString();
    Santri? byLocker;
    for (final d in santriDocs) {
      final s = Santri.fromFirestore(d.data());
      if (activeId.isNotEmpty && s.idSantri == activeId) return s;
      if (s.lockerId == lockerId && byLocker == null) byLocker = s;
    }
    if (byLocker != null) return byLocker;
    if (activeId.isNotEmpty) {
      return Santri(
        idSantri: activeId,
        nama: activeId,
        lockerId: lockerId,
        statusAktif: true,
      );
    }
    return null;
  }

  void _enroll(String lockerId, Santri? owner) {
    if (owner == null) {
      SLActions.toast(context,
          'Locker ini belum punya pemilik. Daftarkan lewat tab Santri.');
      return;
    }
    final santri = Santri(
      idSantri: owner.idSantri,
      nama: owner.nama,
      lockerId: lockerId,
      statusAktif: true,
    );
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FingerprintEnrollmentScreen(santri: santri),
      ),
    );
  }

  void _reset(String lockerId, Santri? owner) {
    if (owner == null) {
      SLActions.toast(context, 'Locker $lockerId sudah kosong.');
      return;
    }
    SLActions.resetOwner(context, lockerId);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _lockers,
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(
              child: Text('Gagal memuat locker', style: p.body));
        }
        if (!snap.hasData) {
          return Center(child: CircularProgressIndicator(color: p.accent));
        }
        final docs = snap.data!.docs;
        if (docs.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: SLEmpty(
                icon: Icons.inventory_2_outlined,
                title: 'Belum ada locker',
                subtitle: 'Tambahkan locker lewat aplikasi web.',
              ),
            ),
          );
        }

        final ids = [
          for (final d in docs) (d.data()['idLocker'] ?? d.id).toString()
        ];
        final index = _selected.clamp(0, docs.length - 1).toInt();
        final data = docs[index].data();
        final id = ids[index];
        final state = LockStateX.fromStatus(data['statusPintu']);
        final open = state == LockState.open;
        final syncing = snap.data!.metadata.isFromCache;

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _santri,
          builder: (context, sSnap) {
            final owner = _ownerOf(id, data, sSnap.data?.docs ?? const []);

            return LayoutBuilder(builder: (context, c) {
              final artH = (c.maxHeight * 0.30).clamp(150.0, 240.0).toDouble();
              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  _TopBar(
                    labels: ids,
                    selected: index,
                    onSelect: (i) => setState(() => _selected = i),
                    userName: widget.userName,
                    onAvatar: () => showMobileAccountSheet(
                      context,
                      name: widget.userName,
                      email: widget.userEmail,
                      roleLabel: widget.roleLabel,
                      onLogout: widget.onLogout,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(child: LockerArt(open: open, height: artH)),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(id, style: p.h1.copyWith(fontSize: 26)),
                      const SizedBox(width: 10),
                      Tooltip(
                        message: syncing ? 'Menyinkronkan' : 'Terhubung',
                        child: Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: syncing ? p.warn : p.ok,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SLPill(state.label, color: open ? p.ok : p.accent),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    owner?.nama ?? 'Belum ada pemilik',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: p.label,
                  ),
                  const SizedBox(height: 22),
                  Center(
                    child: _Control(
                      canControl: widget.canControl,
                      open: open,
                      onUnlock: () => SLActions.remoteUnlock(context, id,
                          custom: widget.onUnlock),
                    ),
                  ),
                  if (widget.canControl) ...[
                    const SizedBox(height: 26),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _RoundAction(
                          icon: Icons.fingerprint_rounded,
                          label: 'Fingerprint',
                          onTap: () => _enroll(id, owner),
                        ),
                        const SizedBox(width: 44),
                        _RoundAction(
                          icon: Icons.person_off_outlined,
                          label: 'Reset',
                          danger: true,
                          onTap: () => _reset(id, owner),
                        ),
                      ],
                    ),
                  ],
                  if (widget.unreadCount > 0) ...[
                    const SizedBox(height: 24),
                    SLGlass(
                      onTap: widget.onAlert,
                      radius: 20,
                      color: p.danger.withAlpha(26),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      child: Row(
                        children: [
                          Icon(Icons.block_rounded, color: p.danger, size: 22),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '${widget.unreadCount} akses ditolak',
                              style: p.title
                                  .copyWith(fontSize: 15, color: p.danger),
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded, color: p.danger),
                        ],
                      ),
                    ),
                  ],
                ],
              );
            });
          },
        );
      },
    );
  }
}

class _TopBar extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;
  final String userName;
  final VoidCallback onAvatar;
  const _TopBar({
    required this.labels,
    required this.selected,
    required this.onSelect,
    required this.userName,
    required this.onAvatar,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    final initial =
        userName.trim().isEmpty ? '?' : userName.trim()[0].toUpperCase();
    return Row(
      children: [
        Expanded(
          child: labels.length > 1
              ? SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: labels.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (_, i) => SLChip(
                      label: labels[i],
                      selected: i == selected,
                      onTap: () => onSelect(i),
                    ),
                  ),
                )
              : Text('Locker', style: p.h2),
        ),
        const SizedBox(width: 12),
        Semantics(
          button: true,
          label: 'Akun',
          child: GestureDetector(
            onTap: onAvatar,
            child: Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration:
                  BoxDecoration(shape: BoxShape.circle, gradient: p.gradient),
              child: Text(initial,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800)),
            ),
          ),
        ),
      ],
    );
  }
}

/// Tombol besar ala remote. Terbuka: lingkaran status (tanpa hitung mundur;
/// kunci mengikuti sensor pintu). Mode pantau: hanya lingkaran status.
class _Control extends StatelessWidget {
  final bool canControl;
  final bool open;
  final VoidCallback onUnlock;
  const _Control({
    required this.canControl,
    required this.open,
    required this.onUnlock,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    if (open) {
      return Column(
        children: [
          const SLDial(size: 128),
          const SizedBox(height: 10),
          Text('Tutup pintu untuk mengunci',
              textAlign: TextAlign.center, style: p.caption),
        ],
      );
    }
    if (!canControl) {
      return Column(
        children: [
          Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: p.surface,
              border: Border.all(color: p.border),
            ),
            child: Icon(Icons.lock_outline_rounded, color: p.accent, size: 44),
          ),
          const SizedBox(height: 10),
          Text('Mode pantau', style: p.caption),
        ],
      );
    }
    return Semantics(
      button: true,
      label: 'Buka locker',
      child: GestureDetector(
        onTap: onUnlock,
        child: Container(
          width: 132,
          height: 132,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [p.gradA, p.gradB],
            ),
            boxShadow: [
              BoxShadow(
                color: p.gradA.withAlpha(110),
                blurRadius: 30,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock_open_rounded, color: Colors.white, size: 46),
              SizedBox(height: 4),
              Text('Buka',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;
  const _RoundAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    final color = danger ? p.danger : p.accent;
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: p.surfaceSolid,
                border: Border.all(color: p.border),
                boxShadow: [
                  BoxShadow(
                      color: p.shadow,
                      blurRadius: 16,
                      offset: const Offset(0, 6)),
                ],
              ),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(height: 8),
            Text(label, style: p.caption.copyWith(color: p.textDim)),
          ],
        ),
      ),
    );
  }
}
