import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide LockState;

import '../../../core/theme/sl_palette.dart';
import '../../../widgets/common/sl_kit.dart';
import '../../../widgets/common/sl_table.dart';

enum _Filter { semua, diizinkan, ditolak }

/// Riwayat akses: `locker-activity` terbaru, filter hasil & locker.
class WebRiwayatScreen extends StatefulWidget {
  const WebRiwayatScreen({super.key});

  @override
  State<WebRiwayatScreen> createState() => _WebRiwayatScreenState();
}

class _WebRiwayatScreenState extends State<WebRiwayatScreen> {
  static const int _step = 100;
  int _limit = _step;
  _Filter _filter = _Filter.semua;
  String _locker = 'Semua Locker';
  late Stream<QuerySnapshot<Map<String, dynamic>>> _stream = _open();
  int? _allowed;
  int? _denied;
  String? _lastId;

  Stream<QuerySnapshot<Map<String, dynamic>>> _open() => FirebaseFirestore
      .instance
      .collection('locker-activity')
      .orderBy('waktu', descending: true)
      .limit(_limit)
      .snapshots();

  Future<void> _loadTotals() async {
    try {
      final col = FirebaseFirestore.instance.collection('locker-activity');
      final a =
          await col.where('hasilAkses', isEqualTo: 'DIIZINKAN').count().get();
      final d =
          await col.where('hasilAkses', isEqualTo: 'DITOLAK').count().get();
      if (!mounted) return;
      setState(() {
        _allowed = a.count ?? 0;
        _denied = d.count ?? 0;
      });
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    _loadTotals();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _stream,
      builder: (context, snap) {
        if (snap.hasError) {
          return const Center(
              child: SLEmpty(
                  icon: Icons.error_outline_rounded,
                  title: 'Gagal memuat riwayat'));
        }
        if (!snap.hasData) {
          return Center(child: CircularProgressIndicator(color: p.accent));
        }
        final docs = snap.data!.docs;
        final all = docs.map((d) => d.data()).toList();
        if (docs.isNotEmpty && docs.first.id != _lastId) {
          _lastId = docs.first.id;
          WidgetsBinding.instance.addPostFrameCallback((_) => _loadTotals());
        }
        final lockers = all
            .map((d) => (d['idLocker'] ?? '').toString().trim())
            .where((id) => id.isNotEmpty && id != '-')
            .toSet()
            .toList()
          ..sort();
        final shown = all.where((d) {
          if (_locker != 'Semua Locker' &&
              (d['idLocker'] ?? '').toString() != _locker) {
            return false;
          }
          if (_filter == _Filter.diizinkan) return d['hasilAkses'] == 'DIIZINKAN';
          if (_filter == _Filter.ditolak) return d['hasilAkses'] == 'DITOLAK';
          return true;
        }).toList();

        return WebPage(
          children: [
            WebStatRow(
              stats: [
                SLStat(
                    icon: Icons.check_rounded,
                    value: _allowed == null ? '-' : '$_allowed',
                    title: 'Diizinkan',
                    color: p.ok),
                SLStat(
                    icon: Icons.block_rounded,
                    value: _denied == null ? '-' : '$_denied',
                    title: 'Ditolak',
                    color: p.danger),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                SLChip(
                    label: 'Semua',
                    selected: _filter == _Filter.semua,
                    onTap: () => setState(() => _filter = _Filter.semua)),
                const SizedBox(width: 10),
                SLChip(
                    label: 'Diizinkan',
                    selected: _filter == _Filter.diizinkan,
                    onTap: () => setState(() => _filter = _Filter.diizinkan)),
                const SizedBox(width: 10),
                SLChip(
                    label: 'Ditolak',
                    selected: _filter == _Filter.ditolak,
                    onTap: () => setState(() => _filter = _Filter.ditolak)),
                const Spacer(),
                if (lockers.isNotEmpty)
                  SizedBox(
                    width: 220,
                    child: DropdownButtonFormField<String>(
                      initialValue:
                          lockers.contains(_locker) ? _locker : 'Semua Locker',
                      decoration: slInput(context,
                          label: 'Locker', icon: Icons.meeting_room_outlined),
                      dropdownColor: p.surfaceSolid,
                      style: p.body,
                      items: [
                        const DropdownMenuItem(
                            value: 'Semua Locker', child: Text('Semua Locker')),
                        ...lockers.map(
                            (id) => DropdownMenuItem(value: id, child: Text(id))),
                      ],
                      onChanged: (v) =>
                          setState(() => _locker = v ?? 'Semua Locker'),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            SLTable(
              headers: const [
                'Waktu',
                'Locker',
                'Santri',
                'Fingerprint',
                'Keterangan',
                'Status'
              ],
              flex: const [3, 1, 3, 2, 3, 2],
              empty: Text('Belum ada catatan', style: p.label),
              rows: [
                for (final d in shown)
                  () {
                    final hasil = (d['hasilAkses'] ?? '').toString();
                    final ok = hasil == 'DIIZINKAN';
                    final denied = hasil == 'DITOLAK';
                    final t = d['waktu'];
                    final ket = (d['keterangan'] ?? '').toString().trim();
                    return <Widget>[
                      SLCell(t is Timestamp ? slDateTime(t.toDate()) : '-'),
                      SLCell('${d['idLocker'] ?? '-'}', strong: true),
                      SLCell('${d['namaSantri'] ?? 'TIDAK_DIKENAL'}'),
                      SLCell('${d['idFingerprint'] ?? '-'}'),
                      SLCell(ket.isEmpty ? '-' : ket),
                      SLPill(
                        ok ? 'Diizinkan' : (denied ? 'Ditolak' : 'Tidak diketahui'),
                        color: ok ? p.ok : (denied ? p.danger : p.textDim),
                      ),
                    ];
                  }(),
              ],
            ),
            if (docs.length >= _limit) ...[
              const SizedBox(height: 14),
              Center(
                child: SizedBox(
                  width: 220,
                  child: SLGhostButton(
                    label: 'Muat lebih banyak',
                    height: 46,
                    onPressed: () => setState(() {
                      _limit += _step;
                      _stream = _open();
                    }),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
