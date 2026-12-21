import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide LockState;

import '../../core/theme/sl_palette.dart';
import '../../models/santri.dart';
import '../../widgets/common/locker_art.dart';
import '../../widgets/common/sl_actions.dart';
import '../../widgets/common/sl_background.dart';
import '../../widgets/common/sl_device_health.dart';
import '../../widgets/common/sl_kit.dart';
import 'fingerprint_enrollment_screen.dart';

/// Detail locker (web & mobile).
///
/// - [canControl] = false (Sarpras / mode pantau): tombol Buka, Daftarkan
///   finger, dan Reset pemilik disembunyikan.
/// - [onRemoteUnlock]: opsional (mis. yang juga mencatat ke remote-unlock-log).
///   Jika null dipakai perintah lama (remoteCommand = UNLOCK).
/// - [dark]: dipertahankan agar pemanggil lama tetap valid; saat ini tampilan
///   hanya light.
class LockerDetailScreen extends StatelessWidget {
  final String idLocker;
  final String idPerangkat;
  final bool dark;
  final bool canControl;
  final Future<void> Function(String idLocker)? onRemoteUnlock;

  const LockerDetailScreen({
    super.key,
    required this.idLocker,
    required this.idPerangkat,
    this.dark = false,
    this.canControl = true,
    this.onRemoteUnlock,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return SLBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          foregroundColor: p.text,
          title: Text('Locker $idLocker', style: p.h2),
        ),
        body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('locker-config')
              .doc(idLocker)
              .snapshots(),
          builder: (context, snapshot) {
            final data = (snapshot.hasData && snapshot.data!.exists)
                ? snapshot.data!.data() ?? <String, dynamic>{}
                : <String, dynamic>{};
            final activeSantriId = (data['activeSantriId'] ?? '').toString();
            final occupied = activeSantriId.isNotEmpty;
            final state = LockStateX.fromStatus(data['statusPintu']);
            final open = state == LockState.open;

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                  children: [
                    Center(child: LockerArt(open: open, height: 210)),
                    const SizedBox(height: 12),
                    Center(
                      child: Text(idPerangkat, style: p.caption),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: SLPill(state.label, color: lockStateColor(p, state)),
                    ),
                    const SizedBox(height: 18),
                    SLGlass(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 6),
                      child: Column(
                        children: [
                          const SLInfoRow('Status perangkat', 'Aktif'),
                          Divider(height: 1, color: p.divider),
                          const SLInfoRow('Sensor', 'JM-101B'),
                          Divider(height: 1, color: p.divider),
                          const SLInfoRow('Pengunci', 'Solenoid 12V'),
                          Divider(height: 1, color: p.divider),
                          const SLInfoRow('Sensor pintu', 'Kunci otomatis'),
                          Divider(height: 1, color: p.divider),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            child: Row(
                              children: [
                                Text('Pemilik', style: p.label),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Align(
                                    alignment: Alignment.centerRight,
                                    child: occupied
                                        ? SLOwnerName(
                                            santriId: activeSantriId,
                                            style: p.body.copyWith(
                                                fontWeight: FontWeight.w800),
                                          )
                                        : Text('Kosong',
                                            style: p.body.copyWith(
                                                fontWeight: FontWeight.w800,
                                                color: p.warn)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Locker terkunci otomatis saat pintu ditutup '
                      '(sensor pintu + solenoid), tanpa batas waktu.',
                      textAlign: TextAlign.center,
                      style: p.caption,
                    ),
                    const SizedBox(height: 22),
                    if (!canControl)
                      SLGlass(
                        child: Row(
                          children: [
                            const SLIconCircle(Icons.visibility_outlined),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                'Mode pantau. Buka locker, daftarkan finger, '
                                'dan ganti pemilik hanya bisa dilakukan '
                                'Admin / Pembina.',
                                style: p.label,
                              ),
                            ),
                          ],
                        ),
                      )
                    else ...[
                      SLPrimaryButton(
                        label: 'Buka locker',
                        icon: Icons.lock_open_rounded,
                        onPressed: () => SLActions.remoteUnlock(
                            context, idLocker,
                            custom: onRemoteUnlock),
                      ),
                      if (occupied) ...[
                        const SizedBox(height: 12),
                        _EnrollButton(
                            idLocker: idLocker, santriId: activeSantriId),
                        const SizedBox(height: 12),
                        SLGhostButton(
                          label: 'Reset / ganti pemilik',
                          icon: Icons.person_remove_outlined,
                          color: p.danger,
                          onPressed: () =>
                              SLActions.resetOwner(context, idLocker),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Tombol "Daftarkan finger" untuk pemilik locker ini. Alur pendaftaran
/// memakai FingerprintEnrollmentScreen (perintah START_ENROLL lama).
class _EnrollButton extends StatelessWidget {
  final String idLocker;
  final String santriId;
  const _EnrollButton({required this.idLocker, required this.santriId});

  @override
  Widget build(BuildContext context) {
    return SLFingerprintCount(
      idSantri: santriId,
      builder: (context, n) {
        final full = n >= 5;
        return SLGhostButton(
          label: full
              ? 'Fingerprint lengkap (5 / 5)'
              : 'Daftarkan finger ($n / 5)',
          icon: full
              ? Icons.check_circle_outline_rounded
              : Icons.fingerprint_rounded,
          onPressed: full
              ? null
              : () async {
                  final snap = await FirebaseFirestore.instance
                      .collection('santri')
                      .doc(santriId)
                      .get();
                  final d = snap.data() ?? <String, dynamic>{};
                  final santri = Santri(
                    idSantri: santriId,
                    nama: (d['nama'] ?? santriId).toString(),
                    lockerId: idLocker,
                    statusAktif: d['statusAktif'] ?? true,
                  );
                  if (!context.mounted) return;
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          FingerprintEnrollmentScreen(santri: santri),
                    ),
                  );
                },
        );
      },
    );
  }
}
