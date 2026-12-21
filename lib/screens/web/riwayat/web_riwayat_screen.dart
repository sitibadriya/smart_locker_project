import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide LockState;

import '../../../core/theme/sl_palette.dart';
import '../../../widgets/common/sl_kit.dart';
import '../../../widgets/common/sl_table.dart';
import 'web_riwayat_detail_screen.dart';

enum _Filter { semua, diizinkan, ditolak }

/// Filter tanggal berdasarkan jam perangkat (zona waktu lokal).
enum _Tanggal { semua, hariIni, kemarin, pilih }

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
  _Tanggal _tanggal = _Tanggal.semua;
  DateTime? _tanggalPilih; // tanggal dari kalender (bila _tanggal == pilih)
  String _locker = _semuaLocker;
  List<String> _lockers = [];

  int? _allowed;
  int? _denied;

  // Pemantau 1 catatan terbaru: bila ada catatan baru dan sedang di halaman 1,
  // halaman 1 dimuat ulang otomatis.
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _newestSub;
  bool _newestPertama = true;
  String? _newestId;

  /// Batas waktu [awal, akhir) untuk filter tanggal; null bila "Semua".
  List<DateTime>? _rentang() {
    final now = DateTime.now();
    final hariIni = DateTime(now.year, now.month, now.day);
    switch (_tanggal) {
      case _Tanggal.semua:
        return null;
      case _Tanggal.hariIni:
        return [hariIni, DateTime(now.year, now.month, now.day + 1)];
      case _Tanggal.kemarin:
        return [DateTime(now.year, now.month, now.day - 1), hariIni];
      case _Tanggal.pilih:
        final d = _tanggalPilih;
        if (d == null) return null;
        return [
          DateTime(d.year, d.month, d.day),
          DateTime(d.year, d.month, d.day + 1),
        ];
    }
  }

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
    final r = _rentang();
    if (r != null) {
      q = q
          .where('waktu',
              isGreaterThanOrEqualTo: Timestamp.fromDate(r[0]))
          .where('waktu', isLessThan: Timestamp.fromDate(r[1]));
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

  void _pilihFilter(_Filter f) {
    if (_filter == f) return;
    setState(() => _filter = f);
    _ulangDariAwal();
  }

  void _pilihTanggal(_Tanggal t) {
    if (_tanggal == t) return;
    setState(() => _tanggal = t);
    _ulangDariAwal();
    _loadTotals();
  }

  /// Buka kalender; hanya tanggal sampai hari ini yang bisa dipilih.
  Future<void> _pilihDariKalender() async {
    final now = DateTime.now();
    final hariIni = DateTime(now.year, now.month, now.day);
    final hasil = await showDatePicker(
      context: context,
      initialDate: _tanggalPilih ?? hariIni,
      firstDate: DateTime(2024),
      lastDate: hariIni,
      helpText: 'Pilih tanggal riwayat',
      cancelText: 'Batal',
      confirmText: 'Pilih',
      fieldLabelText: 'Tanggal',
      fieldHintText: 'bulan/tanggal/tahun',
    );
    if (hasil == null || !mounted) return;
    setState(() {
      _tanggalPilih = hasil;
      _tanggal = _Tanggal.pilih;
    });
    _ulangDariAwal();
    _loadTotals();
  }

  void _bukaDetail(int i) {
    final doc = _rows[i];
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WebRiwayatDetailScreen(id: doc.id, data: doc.data()),
      ),
    );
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
      // Jumlah Diizinkan/Ditolak ikut filter tanggal yang dipilih.
      Query<Map<String, dynamic>> col =
          FirebaseFirestore.instance.collection('locker-activity');
      final r = _rentang();
      if (r != null) {
        col = col
            .where('waktu',
                isGreaterThanOrEqualTo: Timestamp.fromDate(r[0]))
            .where('waktu', isLessThan: Timestamp.fromDate(r[1]));
      }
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
        SLGlass(
          radius: 20,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Wrap(
            spacing: 28,
            runSpacing: 14,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              _Grup(
                label: 'Tanggal',
                child: _Segmen(
                  labels: [
                    'Semua',
                    'Hari ini',
                    'Kemarin',
                    (_tanggal == _Tanggal.pilih && _tanggalPilih != null)
                        ? _fmtTanggal(_tanggalPilih!)
                        : 'Pilih tanggal',
                  ],
                  icons: const [
                    null,
                    null,
                    null,
                    Icons.calendar_month_rounded,
                  ],
                  selected: _tanggal.index,
                  onChanged: (i) {
                    // Kalender selalu dibuka saat tombol ini ditekan,
                    // juga saat sudah aktif (untuk mengganti tanggal).
                    if (_Tanggal.values[i] == _Tanggal.pilih) {
                      _pilihDariKalender();
                    } else {
                      _pilihTanggal(_Tanggal.values[i]);
                    }
                  },
                ),
              ),
              _Grup(
                label: 'Status',
                child: _Segmen(
                  labels: const ['Semua', 'Diizinkan', 'Ditolak'],
                  selected: _filter.index,
                  onChanged: (i) => _pilihFilter(_Filter.values[i]),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_lockers.isNotEmpty)
                    SizedBox(
                      width: 200,
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue:
                            _lockers.contains(_locker) ? _locker : _semuaLocker,
                        decoration: slInput(context,
                            label: 'Locker', icon: Icons.meeting_room_outlined),
                        dropdownColor: p.surfaceSolid,
                        style: p.body,
                        items: [
                          const DropdownMenuItem(
                              value: _semuaLocker, child: Text(_semuaLocker)),
                          ..._lockers.map((id) =>
                              DropdownMenuItem(value: id, child: Text(id))),
                        ],
                        onChanged: (v) {
                          setState(() => _locker = v ?? _semuaLocker);
                          _ulangDariAwal();
                        },
                      ),
                    ),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Muat ulang',
                    onPressed: _loading ? null : _ulangDariAwal,
                    icon: Icon(Icons.refresh_rounded,
                        color: _loading ? p.textDim : p.accent),
                  ),
                ],
              ),
            ],
          ),
        ),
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
          onRowTap: _bukaDetail,
          empty: Text(
            switch (_tanggal) {
              _Tanggal.hariIni => 'Belum ada catatan hari ini',
              _Tanggal.kemarin => 'Tidak ada catatan kemarin',
              _Tanggal.pilih => 'Tidak ada catatan pada tanggal ini',
              _Tanggal.semua => 'Belum ada catatan',
            },
            style: p.label,
          ),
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


/// Contoh: 18 Des 2026.
String _fmtTanggal(DateTime d) {
  const bulan = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];
  return '${d.day} ${bulan[d.month - 1]} ${d.year}';
}

/// Judul kecil di atas satu kelompok kontrol filter.
class _Grup extends StatelessWidget {
  final String label;
  final Widget child;
  const _Grup({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: p.caption),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

/// Pilihan bersegmen: beberapa opsi dalam satu kapsul, yang aktif bergradasi.
/// Lebarnya mengikuti isi (tidak melebar penuh).
class _Segmen extends StatelessWidget {
  final List<String> labels;
  final List<IconData?>? icons;
  final int selected;
  final ValueChanged<int> onChanged;
  const _Segmen({
    required this.labels,
    required this.selected,
    required this.onChanged,
    this.icons,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.surfaceSolid,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: p.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < labels.length; i++)
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: i == selected ? p.gradient : null,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (icons != null && icons![i] != null) ...[
                        Icon(icons![i],
                            size: 16,
                            color: i == selected ? Colors.white : p.accent),
                        const SizedBox(width: 6),
                      ],
                      Text(
                        labels[i],
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: i == selected ? Colors.white : p.text,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
