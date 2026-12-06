import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide LockState;

import '../../../core/theme/sl_palette.dart';
import '../../../repositories/fingerprint_repository.dart';
import '../../../widgets/mobile/mobile_controls.dart';
import '../../../widgets/common/locker_art.dart';
import '../../../widgets/common/sl_actions.dart';
import '../../../widgets/common/sl_kit.dart';
import '../../shared/locker_detail_screen.dart';

/// Halaman Locker. Firestore dan navigasi lama dipertahankan:
/// tambah/edit/hapus ke `locker-config`, detail ke LockerDetailScreen,
/// remote unlock & reset pemilik lewat LockerRepository.
class MobileLockerScreen extends StatefulWidget {
  /// false untuk Sarpras: menyembunyikan buka locker dan reset/ganti pemilik.
  final bool canManageOwner;

  /// false untuk Sarpras (mode pantau): tanpa tambah/edit/hapus.
  final bool canEdit;

  /// Opsional: aksi "Ganti pemilik" khusus. Jika null memakai Reset pemilik.
  final void Function(String idLocker)? onGantiPemilik;

  final bool? canControl;

  /// Opsional: fungsi remote unlock (mis. yang mencatat ke remote-unlock-log).
  final Future<void> Function(String idLocker)? onRemoteUnlock;

  const MobileLockerScreen({
    super.key,
    this.canManageOwner = true,
    this.canEdit = true,
    this.onGantiPemilik,
    this.canControl,
    this.onRemoteUnlock,
  });

  @override
  State<MobileLockerScreen> createState() => _MobileLockerScreenState();
}

class _MobileLockerScreenState extends State<MobileLockerScreen> {
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _stream =
      FirebaseFirestore.instance.collection('locker-config').snapshots();
  late final Stream<List<Map<String, dynamic>>> _fpStream =
      FingerprintRepository().watchAllFingerprintMapping();

  void _openDetail(String lockerId, String deviceId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LockerDetailScreen(
          idLocker: lockerId,
          idPerangkat: deviceId == '-' ? 'esp32-locker-01' : deviceId,
          canControl: widget.canControl ?? widget.canManageOwner,
          onRemoteUnlock: widget.onRemoteUnlock,
        ),
      ),
    );
  }

  void _onMenu(String v, String lockerId, String deviceId) {
    switch (v) {
      case 'detail':
        _openDetail(lockerId, deviceId);
        break;
      case 'buka':
        SLActions.remoteUnlock(context, lockerId, custom: widget.onRemoteUnlock);
        break;
      case 'edit':
        SLActions.lockerForm(context,
            lockerId: lockerId, currentDeviceId: deviceId);
        break;
      case 'ganti':
        widget.onGantiPemilik?.call(lockerId);
        break;
      case 'reset':
        SLActions.resetOwner(context, lockerId);
        break;
      case 'hapus':
        SLActions.deleteLocker(context, lockerId);
        break;
    }
  }

  Widget _cardFor(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    var deviceId = (data['idPerangkat'] ??
            data['deviceId'] ??
            data['device_id'] ??
            '')
        .toString()
        .trim();
    if (deviceId.isEmpty) deviceId = '-';
    return _LockerCard(
      lockerId: doc.id,
      deviceId: deviceId,
      activeSantriId: (data['activeSantriId'] ?? '').toString(),
      state: LockStateX.fromStatus(data['statusPintu']),
      canEdit: widget.canEdit,
      canManage: widget.canManageOwner,
      hasGanti: widget.onGantiPemilik != null,
      onTap: () => _openDetail(doc.id, deviceId),
      onMenu: (v) => _onMenu(v, doc.id, deviceId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: widget.canEdit
          ? SLFab(
              tooltip: 'Tambah locker',
              onPressed: () => SLActions.lockerForm(context),
            )
          : null,
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: p.accent));
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Gagal memuat locker:\n${snapshot.error}',
                    textAlign: TextAlign.center, style: p.body),
              ),
            );
          }

          final docs = snapshot.data?.docs ?? [];
          final syncing = snapshot.data?.metadata.isFromCache ?? false;

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
            children: [
              SLHeader(
                  title: 'Locker',
                  caption: '${docs.length} unit',
                  showThemeToggle: true),
              const SizedBox(height: 18),
              if (docs.isEmpty)
                const SLEmpty(
                  icon: Icons.inventory_2_outlined,
                  title: 'Belum ada unit locker',
                  subtitle: 'Tekan + untuk menambahkan locker.',
                ),
              LayoutBuilder(builder: (context, c) {
                // Sempit: satu kolom. Lebar / HP mendatar: dua kolom.
                final cols = c.maxWidth >= 560 ? 2 : 1;
                final w = (c.maxWidth - 12 * (cols - 1)) / cols;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final doc in docs)
                      SizedBox(width: w, child: _cardFor(doc)),
                  ],
                );
              }),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: SLStat(
                      icon: syncing ? Icons.sync_rounded : Icons.check_rounded,
                      value: syncing ? 'Sinkron' : 'Terhubung',
                      title: 'Sistem',
                      color: syncing ? p.warn : p.ok,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StreamBuilder<List<Map<String, dynamic>>>(
                      stream: _fpStream,
                      builder: (context, fp) => SLStat(
                        icon: Icons.fingerprint_rounded,
                        value: '${(fp.data ?? const []).length} aktif',
                        title: 'Fingerprint',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LockerCard extends StatelessWidget {
  final String lockerId;
  final String deviceId;
  final String activeSantriId;
  final LockState state;
  final bool canEdit;
  final bool canManage;
  final bool hasGanti;
  final VoidCallback onTap;
  final ValueChanged<String> onMenu;

  const _LockerCard({
    required this.lockerId,
    required this.deviceId,
    required this.activeSantriId,
    required this.state,
    required this.canEdit,
    required this.canManage,
    required this.hasGanti,
    required this.onTap,
    required this.onMenu,
  });

  PopupMenuItem<String> _item(BuildContext context, String value,
      IconData icon, String label,
      {Color? color}) {
    final p = context.sl;
    final c = color ?? p.text;
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 20, color: c),
          const SizedBox(width: 12),
          Text(label, style: p.body.copyWith(color: c)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    final terpakai = activeSantriId.isNotEmpty;
    return SLGlass(
      padding: const EdgeInsets.fromLTRB(16, 14, 4, 14),
      onTap: onTap,
      child: Row(
        children: [
          LockerArt(open: state == LockState.open, height: 70),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(lockerId, style: p.h2),
                    const SizedBox(width: 8),
                    MobileLockPill(state),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  deviceId == '-' ? 'Perangkat belum terhubung' : deviceId,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: p.caption.copyWith(color: p.dimAA),
                ),
                const SizedBox(height: 6),
                terpakai
                    ? SLOwnerName(
                        santriId: activeSantriId,
                        prefix: 'Terpakai · ',
                        style: p.caption.copyWith(
                            color: p.accent, fontWeight: FontWeight.w800),
                      )
                    : Text('Tersedia',
                        style: p.caption.copyWith(
                            color: p.dimAA, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Aksi locker',
            padding: const EdgeInsets.all(12), // 24 + 2x12 = target 48
            icon: Icon(Icons.more_vert_rounded, color: p.dimAA),
            onSelected: onMenu,
            itemBuilder: (_) => [
              _item(context, 'detail', Icons.open_in_new_rounded, 'Detail'),
              if (canManage)
                _item(context, 'buka', Icons.lock_open_rounded, 'Buka locker'),
              if (canEdit)
                _item(context, 'edit', Icons.edit_outlined, 'Edit perangkat'),
              if (canManage && hasGanti)
                _item(context, 'ganti', Icons.swap_horiz_rounded,
                    'Ganti pemilik'),
              if (canManage)
                _item(context, 'reset', Icons.person_off_outlined,
                    'Reset / ganti pemilik',
                    color: p.warnAA),
              if (canEdit)
                _item(context, 'hapus', Icons.delete_outline_rounded, 'Hapus',
                    color: p.danger),
            ],
          ),
        ],
      ),
    );
  }
}
