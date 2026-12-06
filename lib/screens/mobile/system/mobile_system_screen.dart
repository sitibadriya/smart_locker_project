import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide LockState;

import '../../../core/theme/sl_palette.dart';
import '../../../repositories/fingerprint_repository.dart';
import '../../../widgets/common/sl_device_health.dart';
import '../../../widgets/common/sl_kit.dart';

/// Status sistem: koneksi ke server dan kondisi locker (realtime, hanya baca).
class MobileSystemScreen extends StatefulWidget {
  final VoidCallback onBack;
  const MobileSystemScreen({super.key, required this.onBack});

  @override
  State<MobileSystemScreen> createState() => _MobileSystemScreenState();
}

class _MobileSystemScreenState extends State<MobileSystemScreen> {
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _lockers =
      FirebaseFirestore.instance
          .collection('locker-config')
          .snapshots(includeMetadataChanges: true);
  late final Stream<List<Map<String, dynamic>>> _fingerprints =
      FingerprintRepository().watchAllFingerprintMapping();

  @override
  Widget build(BuildContext context) => SLTicker(builder: _buildBody);

  Widget _buildBody(BuildContext context) {
    final p = context.sl;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _lockers,
      builder: (context, snap) {
        final error = snap.hasError;
        final loading = !snap.hasData && !error;
        final docs = snap.data?.docs ?? const [];
        final syncing = snap.data?.metadata.isFromCache ?? false;

        final Color color;
        final IconData icon;
        final String title;
        final String desc;
        if (error) {
          color = p.danger;
          icon = Icons.cloud_off_rounded;
          title = 'Server tidak terhubung';
          desc = 'Data locker tidak dapat dimuat. Periksa koneksi internet.';
        } else if (loading) {
          color = p.textDim;
          icon = Icons.sync_rounded;
          title = 'Memeriksa…';
          desc = 'Menghubungkan ke server.';
        } else if (syncing) {
          color = p.warn;
          icon = Icons.sync_rounded;
          title = 'Menyinkronkan';
          desc = 'Menampilkan data tersimpan sampai koneksi pulih.';
        } else {
          color = p.ok;
          icon = Icons.cloud_done_rounded;
          title = 'Server terhubung';
          desc = 'Data diterima langsung dari server. Ini belum berarti '
              'perangkat ESP32 aktif; lihat status tiap locker di bawah.';
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            SLHeader(
              title: 'Status sistem',
              caption: 'Koneksi dan perangkat',
              onBack: widget.onBack,
              showThemeToggle: true,
            ),
            const SizedBox(height: 18),
            SLGlass(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  SLIconCircle(icon, color: color, size: 60),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: p.h2.copyWith(color: color)),
                        const SizedBox(height: 4),
                        Text(desc, style: p.caption),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: SLStat(
                    icon: Icons.meeting_room_outlined,
                    value: '${docs.length}',
                    title: 'Locker',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StreamBuilder<List<Map<String, dynamic>>>(
                    stream: _fingerprints,
                    builder: (context, fp) {
                      final n = (fp.data ?? const <Map<String, dynamic>>[])
                          .where((e) => e['statusAktif'] == true)
                          .length;
                      return SLStat(
                        icon: Icons.fingerprint_rounded,
                        value: '$n',
                        title: 'Fingerprint',
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ...docs.map((d) {
              final data = d.data();
              var device = (data['idPerangkat'] ??
                      data['deviceId'] ??
                      data['device_id'] ??
                      '-')
                  .toString();
              if (device.trim().isEmpty) device = '-';
              final dev = DeviceStatus.from(data);
              final state =
                  dev.doorState(LockStateX.fromStatus(data['statusPintu']));
              return SLGlass(
                margin: const EdgeInsets.only(bottom: 10),
                radius: 22,
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const SLIconCircle(Icons.meeting_room_outlined, size: 42),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(d.id, style: p.title),
                          const SizedBox(height: 2),
                          Text(device, style: p.caption),
                          const SizedBox(height: 2),
                          Text(
                            dev.badgeText,
                            maxLines: 2,
                            style: p.caption.copyWith(
                                color: dev.color(p),
                                fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                    SLPill(state.label,
                        color: lockStateColor(p, state)),
                  ],
                ),
              );
            }),
          ],
        );
      },
    );
  }
}
