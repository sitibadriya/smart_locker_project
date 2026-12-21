import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide LockState;

import '../../../core/theme/sl_palette.dart';
import '../../../widgets/common/sl_kit.dart';
import '../../../widgets/common/sl_table.dart';

enum _Filter { semua, diizinkan, ditolak }

enum _DateFilter { semua, hariIni, kemarin }

/// Riwayat akses: `locker-activity`, terbaru di atas, waktu di kolom pertama.
///
/// Data TIDAK diambil sekaligus. Tiap halaman hanya mengambil [_pageSize]
/// catatan dari Firestore (memakai kursor `startAfterDocument`), lalu tombol
/// "Berikutnya" mengambil halaman selanjutnya. Satu catatan ekstra diminta
/// hanya untuk mengetahui apakah masih ada halaman berikutnya.
class WebRiwayatScreen extends StatefulWidget {
  const WebRiwayatScreen({super.key});

  @override
  State<WebRiwayatScreen> createState() => _WebRiwayatScreenState();
}

class _WebRiwayatScreenState extends State<WebRiwayatScreen> {
  _DateFilter _dateFilter = _DateFilter.semua;
  static const int _pageSize = 15; // 10-20 baris per halaman (arahan P14)
  static const String _semuaLocker = 'Semua Locker';

  final ScrollController _scroll = ScrollController();

  // _cursors[i] = dokumen terakhir halaman i-1 (awal halaman i). Halaman 0 = null.
  final List<QueryDocumentSnapshot<Map<String, dynamic>>?> _cursors = [null];
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _rows = [];
  int _pageIndex = 0;
  bool _hasNext = false;
  bool _loading = true;
  Object? _error;
  int _token = 0; // mengabaikan balasan lama bila pengguna cepat berpindah

  _Filter _filter = _Filter.semua;
  String _locker = _semuaLocker;
  List<String> _lockers = [];

  int? _allowed;
  int? _denied;

  // Pemantau 1 catatan terbaru: bila ada catatan baru dan sedang di halaman 1,
  // halaman 1 dimuat ulang otomatis.
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _newestSub;
  bool _newestPertama = true;
  String? _newestId;

  Query<Map<String, dynamic>> _query() {
    Query<Map<String, dynamic>> q =
        FirebaseFirestore.instance.collection('locker-activity');
    if (_locker != _semuaLocker) {
      q = q.where('idLocker', isEqualTo: _locker);
    }
    if (_filter == _Filter.diizinkan) {
      q = q.where('hasilAkses', isEqualTo: 'DIIZINKAN');
    } else if (_filter == _Filter.ditolak) {
      q = q.where('hasilAkses', isEqualTo: 'DITOLAK');
    }

    // Filter tanggal memakai batas awal dan akhir hari berdasarkan waktu lokal.
    final sekarang = DateTime.now();
    final awalHariIni =
        DateTime(sekarang.year, sekarang.month, sekarang.day);

    if (_dateFilter == _DateFilter.hariIni) {
      q = q
          .where(
            'waktu',
            isGreaterThanOrEqualTo: Timestamp.fromDate(awalHariIni),
          )
          .where(
            'waktu',
            isLessThan:
                Timestamp.fromDate(awalHariIni.add(const Duration(days: 1))),
          );
    } else if (_dateFilter == _DateFilter.kemarin) {
      final awalKemarin =
          awalHariIni.subtract(const Duration(days: 1));
      q = q
          .where(
            'waktu',
            isGreaterThanOrEqualTo: Timestamp.fromDate(awalKemarin),
          )
          .where(
            'waktu',
            isLessThan: Timestamp.fromDate(awalHariIni),
          );
    }

    return q.orderBy('waktu', descending: true);
  }

  Future<void> _load(int index) async {
    final token = ++_token;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      var q = _query();
      final cursor = _cursors[index];
      if (cursor != null) q = q.startAfterDocument(cursor);
      final snap = await q.limit(_pageSize + 1).get();
      if (!mounted || token != _token) return;

      final docs = snap.docs;
      final hasNext = docs.length > _pageSize;
      final rows = hasNext ? docs.sublist(0, _pageSize) : docs;
      setState(() {
        _pageIndex = index;
        _rows = rows;
        _hasNext = hasNext;
        _loading = false;
        if (_cursors.length > index + 1) {
          _cursors.removeRange(index + 1, _cursors.length);
        }
        if (hasNext) _cursors.add(rows.last);
      });
    } catch (e) {
      if (!mounted || token != _token) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  /// Filter berubah: kembali ke halaman pertama.
  void _ulangDariAwal() {
    _cursors
      ..clear()
      ..add(null);
    _pageIndex = 0;
    _load(0);
  }

  void _goTo(int index) {
    _load(index);
    if (_scroll.hasClients) {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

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

  Future<void> _loadLockers() async {
    try {
      final snap =
          await FirebaseFirestore.instance.collection('locker-config').get();
      final ids = snap.docs.map((d) => d.id).toList()..sort();
      if (!mounted) return;
      setState(() => _lockers = ids);
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    scheduleMicrotask(() {
      if (!mounted) return;
      _load(0);
      _loadTotals();
      _loadLockers();
    });
    _newestSub = FirebaseFirestore.instance
        .collection('locker-activity')
        .orderBy('waktu', descending: true)
        .limit(1)
        .snapshots()
        .listen((snap) {
      final id = snap.docs.isEmpty ? null : snap.docs.first.id;
      if (_newestPertama) {
        _newestPertama = false;
        _newestId = id;
        return;
      }
      if (id == _newestId) return;
      _newestId = id;
      _loadTotals();
      if (mounted && _pageIndex == 0 && !_loading) _load(0);
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _newestSub?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  String _pesanError(Object e) {
    final t = e.toString();
    if (t.contains('failed-precondition')) {
      return 'Filter ini butuh indeks Firestore. Jalankan '
          '"firebase deploy --only firestore:indexes" (berkas '
          'firestore.indexes.json), atau buka tautan indeks yang muncul di '
          'konsol browser.';
    }
    if (t.contains('permission-denied')) {
      return 'Akun ini tidak punya izin membaca riwayat.';
    }
    return 'Gagal memuat riwayat. Periksa koneksi internet, lalu coba lagi.';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.sl;

    if (_loading && _rows.isEmpty && _error == null) {
      return Center(child: CircularProgressIndicator(color: p.accent));
    }

    final start = _pageIndex * _pageSize;

    return WebPage(
      controller: _scroll,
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
        LayoutBuilder(builder: (context, c) {
          final narrow = c.maxWidth < 940;

          void pilih(_Filter f) {
            setState(() => _filter = f);
            _ulangDariAwal();
          }

          void pilihTanggal(_DateFilter f) {
            setState(() => _dateFilter = f);
            _ulangDariAwal();
          }

          final chips = <Widget>[
            SLChip(
                label: 'Semua',
                selected: _filter == _Filter.semua,
                onTap: () => pilih(_Filter.semua)),
            SLChip(
                label: 'Diizinkan',
                selected: _filter == _Filter.diizinkan,
                onTap: () => pilih(_Filter.diizinkan)),
            SLChip(
                label: 'Ditolak',
                selected: _filter == _Filter.ditolak,
                onTap: () => pilih(_Filter.ditolak)),
            SLChip(
                label: 'Hari Ini',
                selected: _dateFilter == _DateFilter.hariIni,
                onTap: () => pilihTanggal(_DateFilter.hariIni)),
            SLChip(
                label: 'Kemarin',
                selected: _dateFilter == _DateFilter.kemarin,
                onTap: () => pilihTanggal(_DateFilter.kemarin)),
            SLChip(
                label: 'Semua Tanggal',
                selected: _dateFilter == _DateFilter.semua,
                onTap: () => pilihTanggal(_DateFilter.semua)),
          ];

          final refresh = IconButton(
            tooltip: 'Muat ulang',
            onPressed: _loading ? null : _ulangDariAwal,
            icon: Icon(Icons.refresh_rounded,
                color: _loading ? p.textDim : p.accent),
          );

          final dropdown = DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _lockers.contains(_locker) ? _locker : _semuaLocker,
            decoration: slInput(context,
                label: 'Locker', icon: Icons.meeting_room_outlined),
            dropdownColor: p.surfaceSolid,
            style: p.body,
            items: [
              const DropdownMenuItem(
                  value: _semuaLocker, child: Text(_semuaLocker)),
              ..._lockers
                  .map((id) => DropdownMenuItem(value: id, child: Text(id))),
            ],
            onChanged: (v) {
              setState(() => _locker = v ?? _semuaLocker);
              _ulangDariAwal();
            },
          );

          // Layar sempit: chip + tombol muat ulang boleh turun baris,
          // pilihan locker selebar penuh di bawahnya.
          if (narrow) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [...chips, refresh],
                ),
                if (_lockers.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  dropdown,
                ],
              ],
            );
          }

          return Row(
            children: [
              for (var i = 0; i < chips.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                chips[i],
              ],
              const Spacer(),
              refresh,
              if (_lockers.isNotEmpty) ...[
                const SizedBox(width: 8),
                SizedBox(width: 220, child: dropdown),
              ],
            ],
          );
        }),
        const SizedBox(height: 16),
        if (_error != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: p.danger.withAlpha(24),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              _pesanError(_error!),
              style: p.caption
                  .copyWith(color: p.danger, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (_loading) ...[
          LinearProgressIndicator(
            color: p.accent,
            backgroundColor: p.accent.withAlpha(30),
            minHeight: 3,
          ),
          const SizedBox(height: 8),
        ],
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
            for (final doc in _rows)
              () {
                final d = doc.data();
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
        if (_rows.isNotEmpty || _pageIndex > 0) ...[
          const SizedBox(height: 14),
          LayoutBuilder(builder: (context, c) {
            final info = Text(
              _rows.isEmpty
                  ? 'Halaman ${_pageIndex + 1}'
                  : 'Halaman ${_pageIndex + 1} · menampilkan '
                      '${start + 1}–${start + _rows.length} '
                      '($_pageSize catatan per halaman)',
              style: p.caption,
            );
            final prev = SLGhostButton(
              label: 'Sebelumnya',
              height: 46,
              onPressed: (_pageIndex > 0 && !_loading)
                  ? () => _goTo(_pageIndex - 1)
                  : null,
            );
            final next = SLPrimaryButton(
              label: 'Berikutnya',
              height: 46,
              onPressed:
                  (_hasNext && !_loading) ? () => _goTo(_pageIndex + 1) : null,
            );

            // Layar sempit: keterangan di atas, dua tombol berdampingan.
            if (c.maxWidth < 560) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  info,
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: prev),
                      const SizedBox(width: 12),
                      Expanded(child: next),
                    ],
                  ),
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: info),
                SizedBox(width: 150, child: prev),
                const SizedBox(width: 12),
                SizedBox(width: 150, child: next),
              ],
            );
          }),
        ],
      ],
    );
  }
}
