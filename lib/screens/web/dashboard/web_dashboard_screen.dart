import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide LockState;

import '../../../core/theme/sl_palette.dart';
import '../../../models/santri.dart';
import '../../../repositories/fingerprint_repository.dart';
import '../../../widgets/common/locker_art.dart';
import '../../../widgets/common/sl_actions.dart';
import '../../../widgets/common/sl_device_health.dart';
import '../../../widgets/common/sl_kit.dart';
import '../../../widgets/common/sl_table.dart';

/// Dashboard web: ringkasan, kartu locker (status dari sensor pintu), dan
/// aktivitas terbaru. Semua data memakai koleksi/stream yang sudah ada.
class WebDashboardScreen extends StatefulWidget {
  const WebDashboardScreen({super.key});

  @override
  State<WebDashboardScreen> createState() => _WebDashboardScreenState();
}

class _WebDashboardScreenState extends State<WebDashboardScreen> {
  final _repo = FingerprintRepository();
  late final Stream<List<Santri>> _santri = _repo.watchSantriAktif();
  late final Stream<List<Map<String, dynamic>>> _fp =
      _repo.watchAllFingerprintMapping();
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _lockers =
      FirebaseFirestore.instance
          .collection('locker-config')
          .snapshots(includeMetadataChanges: true);
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _activity =
      FirebaseFirestore.instance
          .collection('locker-activity')
          .orderBy('waktu', descending: true)
          .limit(8)
          .snapshots();

  int? _allowed;
  int? _denied;
  String? _lastId;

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
    return WebPage(
      children: [
        StreamBuilder<List<Santri>>(
          stream: _santri,
          builder: (context, sSnap) => StreamBuilder<List<Map<String, dynamic>>>(
            stream: _fp,
            builder: (context, fSnap) => WebStatRow(
              stats: [
                SLStat(
                  icon: Icons.groups_outlined,
                  value: '${(sSnap.data ?? const []).length}',
                  title: 'Santri aktif',
                ),
                SLStat(
                  icon: Icons.fingerprint_rounded,
                  value: '${(fSnap.data ?? const []).length}',
                  title: 'Fingerprint',
                ),
                SLStat(
                  icon: Icons.check_rounded,
                  value: _allowed == null ? '-' : '$_allowed',
                  title: 'Diizinkan',
                  color: p.ok,
                ),
                SLStat(
                  icon: Icons.block_rounded,
                  value: _denied == null ? '-' : '$_denied',
                  title: 'Ditolak',
                  color: p.danger,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _lockers,
          builder: (context, snap) {
            final docs = snap.data?.docs ?? const [];
            if (docs.isEmpty) {
              return const SLEmpty(
                icon: Icons.inventory_2_outlined,
                title: 'Belum ada locker terdaftar',
              );
            }
            return LayoutBuilder(builder: (context, c) {
              final cols = c.maxWidth >= 700 ? 2 : 1;
              final w = (c.maxWidth - 14 * (cols - 1)) / cols;
              return Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  for (final d in docs)
                    SizedBox(width: w, child: _LockerSummary(doc: d)),
                ],
              );
            });
          },
        ),
        const SizedBox(height: 18),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _activity,
          builder: (context, snap) {
            final docs = snap.data?.docs ?? const [];
            if (docs.isNotEmpty && docs.first.id != _lastId) {
              _lastId = docs.first.id;
              WidgetsBinding.instance
                  .addPostFrameCallback((_) => _loadTotals());
            }
            return SLTable(
              headers: const ['Aktivitas', 'Waktu', 'Status'],
              flex: const [4, 3, 2],
              empty: Text('Belum ada aktivitas', style: p.label),
              rows: [
                for (final d in docs)
                  () {
                    final m = d.data();
                    final hasil = (m['hasilAkses'] ?? '').toString();
                    final ok = hasil == 'DIIZINKAN';
                    final t = m['waktu'];
                    final nama = (m['namaSantri'] ?? 'TIDAK_DIKENAL').toString();
                    return <Widget>[
                      SLCell('${m['idLocker'] ?? '-'} · $nama'),
                      SLCell(t is Timestamp ? slDateTime(t.toDate()) : '-'),
                      SLPill(ok ? 'Diizinkan' : 'Ditolak',
                          color: ok ? p.ok : p.danger),
                    ];
                  }(),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _LockerSummary extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  const _LockerSummary({required this.doc});

  @override
  Widget build(BuildContext context) => SLTicker(builder: _buildCard);

  Widget _buildCard(BuildContext context) {
    final p = context.sl;
    final data = doc.data();
    final dev = DeviceStatus.from(data);
    final block = dev.blockFor(
      phoneOffline: doc.metadata.isFromCache,
      sending: doc.metadata.hasPendingWrites,
    );
    final state = dev.doorState(LockStateX.fromStatus(data['statusPintu']));
    final open = state == LockState.open;
    final device = (data['idPerangkat'] ?? '-').toString();
    final owner = (data['activeSantriId'] ?? '').toString();

    return SLGlass(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          LockerArt(open: open, height: 96),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(doc.id, style: p.h2),
                const SizedBox(height: 2),
                owner.isEmpty
                    ? Text(device, style: p.caption)
                    : Row(
                        children: [
                          Flexible(
                              child: Text('$device · ',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: p.caption)),
                          Flexible(
                            child: SLOwnerName(
                                santriId: owner, style: p.caption),
                          ),
                        ],
                      ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SLPill(state.label, color: lockStateColor(p, state)),
                    if (dev.hasHeartbeat) SLDeviceBadge(status: dev),
                  ],
                ),
                if (block != UnlockBlock.none && !open) ...[
                  const SizedBox(height: 8),
                  Text(
                    '${block.title}. ${block.subtitle(dev)}',
                    style: p.caption.copyWith(
                        color: block.tone == NoticeTone.danger
                            ? p.danger
                            : p.warn,
                        fontWeight: FontWeight.w700),
                  ),
                ],
              ],
            ),
          ),
          Tooltip(
            message: block == UnlockBlock.none ? 'Buka locker' : block.title,
            child: IconButton(
              onPressed: (open || block != UnlockBlock.none)
                  ? null
                  : () => SLActions.remoteUnlock(context, doc.id),
              icon: Icon(Icons.lock_open_rounded,
                  color: (open || block != UnlockBlock.none)
                      ? p.textDim
                      : p.accent),
            ),
          ),
        ],
      ),
    );
  }
}
