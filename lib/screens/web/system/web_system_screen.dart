import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide LockState;

import '../../../core/theme/sl_palette.dart';
import '../../../models/pengaturan.dart';
import '../../../repositories/fingerprint_repository.dart';
import '../../../widgets/common/pengaturan_builder.dart';
import '../../../widgets/common/sl_device_health.dart';
import '../../../widgets/common/sl_kit.dart';
import '../../../widgets/common/sl_table.dart';

/// Status sistem: koneksi ke server dan kondisi perangkat (hanya baca).
class WebSystemScreen extends StatefulWidget {
  const WebSystemScreen({super.key});

  @override
  State<WebSystemScreen> createState() => _WebSystemScreenState();
}

class _WebSystemScreenState extends State<WebSystemScreen> {
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _lockers =
      FirebaseFirestore.instance
          .collection('locker-config')
          .snapshots(includeMetadataChanges: true);
  late final Stream<List<Map<String, dynamic>>> _fp =
      FingerprintRepository().watchAllFingerprintMapping();

  @override
  Widget build(BuildContext context) => PengaturanBuilder(
        builder: (context, pg) =>
            SLTicker(builder: (c) => _buildBody(c, pg)),
      );

  Widget _buildBody(BuildContext context, Pengaturan pg) {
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

        return WebPage(
          children: [
            SLGlass(
              padding: const EdgeInsets.all(24),
              child: Row(
                children: [
                  SLIconCircle(icon, color: color, size: 64),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: p.h1.copyWith(color: color)),
                        const SizedBox(height: 4),
                        Text(desc, style: p.label),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            WebStatRow(
              stats: [
                SLStat(
                    icon: Icons.meeting_room_outlined,
                    value: '${docs.length}',
                    title: 'Locker'),
                StreamBuilder<List<Map<String, dynamic>>>(
                  stream: _fp,
                  builder: (context, f) => SLStat(
                    icon: Icons.fingerprint_rounded,
                    value:
                        '${(f.data ?? const <Map<String, dynamic>>[]).where((e) => e['statusAktif'] == true).length}',
                    title: 'Fingerprint aktif',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SLTable(
              headers: const ['Locker', 'Perangkat', 'Kondisi', 'Pintu'],
              flex: const [2, 3, 4, 2],
              empty: Text('Belum ada locker', style: p.label),
              rows: [
                for (final d in docs)
                  () {
                    final data = d.data();
                    var device = (data['idPerangkat'] ??
                            data['deviceId'] ??
                            data['device_id'] ??
                            '-')
                        .toString();
                    if (device.trim().isEmpty) device = '-';
                    final dev = DeviceStatus.from(
                      data,
                      staleAfter: pg.dataLama,
                      offlineAfter: pg.tidakAktif,
                    );
                    final st = dev.doorStateStrict(
                        LockStateX.fromStatus(data['statusPintu']));
                    return <Widget>[
                      SLCell(d.id, strong: true),
                      SLCell(device),
                      SLCell(
                        dev.inactive
                            ? 'Perangkat tidak aktif · ${dev.lastDataText}'
                            : dev.badgeText,
                        color: dev.color(p),
                      ),
                      SLPill(st.label, color: lockStateColor(p, st)),
                    ];
                  }(),
              ],
            ),
          ],
        );
      },
    );
  }
}
