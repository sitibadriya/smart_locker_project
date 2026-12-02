import 'package:flutter/material.dart' hide LockState;

import '../../../core/theme/sl_palette.dart';
import '../../../repositories/fingerprint_repository.dart';
import '../../../widgets/common/sl_kit.dart';
import '../../../widgets/common/sl_table.dart';

/// Data sidik jari (fingerprint-mapping aktif), hanya baca.
/// Pendaftaran jari baru lewat Data Santri / detail locker.
class WebFingerprintScreen extends StatefulWidget {
  const WebFingerprintScreen({super.key});

  @override
  State<WebFingerprintScreen> createState() => _WebFingerprintScreenState();
}

class _WebFingerprintScreenState extends State<WebFingerprintScreen> {
  late final Stream<List<Map<String, dynamic>>> _stream =
      FingerprintRepository().watchAllFingerprintMapping();

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _stream,
      builder: (context, snap) {
        final list = snap.data ?? const <Map<String, dynamic>>[];
        final aktif = list.where((e) => e['statusAktif'] == true).length;
        return WebPage(
          children: [
            WebStatRow(
              stats: [
                SLStat(
                    icon: Icons.fingerprint_rounded,
                    value: '${list.length}',
                    title: 'Total'),
                SLStat(
                    icon: Icons.check_rounded,
                    value: '$aktif',
                    title: 'Aktif',
                    color: p.ok),
              ],
            ),
            const SizedBox(height: 16),
            SLTable(
              headers: const [
                'ID fingerprint',
                'Sensor',
                'Santri',
                'ID santri',
                'Locker',
                'Status'
              ],
              flex: const [2, 1, 3, 2, 1, 2],
              empty: Text(snap.hasError ? 'Gagal memuat data' : 'Belum ada fingerprint',
                  style: p.label),
              rows: [
                for (final f in list)
                  <Widget>[
                    SLCell('${f['idFingerprint'] ?? '-'}', strong: true),
                    SLCell('${f['idSensor'] ?? '-'}'),
                    SLCell('${f['namaSantri'] ?? '-'}'),
                    SLCell('${f['idSantri'] ?? '-'}'),
                    SLCell('${f['idLocker'] ?? '-'}'),
                    SLPill(f['statusAktif'] == true ? 'Aktif' : 'Nonaktif',
                        color: f['statusAktif'] == true ? p.ok : p.danger),
                  ],
              ],
            ),
          ],
        );
      },
    );
  }
}
