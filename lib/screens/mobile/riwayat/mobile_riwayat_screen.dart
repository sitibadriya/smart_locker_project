import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide LockState;

import '../../../core/theme/sl_palette.dart';
import '../../../widgets/common/sl_kit.dart';
import '../../../widgets/common/sl_pager.dart';

enum _Filter { semua, diizinkan, ditolak }

/// Riwayat akses. Sumber data sama: `locker-activity` diurutkan `waktu`
/// terbaru. Data dimuat per 100 catatan ("Muat lebih banyak" menambah 100),
/// lalu ditampilkan per halaman berisi 20 catatan dengan nomor halaman.
class MobileRiwayatScreen extends StatefulWidget {
  const MobileRiwayatScreen({super.key});

  @override
  State<MobileRiwayatScreen> createState() => _MobileRiwayatScreenState();
}

class _MobileRiwayatScreenState extends State<MobileRiwayatScreen> {
  static const int _step = 100; // jumlah catatan yang dimuat dari Firestore
  static const int _pageSize = 20; // jumlah catatan per halaman

  int _limit = _step;
  int _page = 1;
  final ScrollController _scroll = ScrollController();
  _Filter _filter = _Filter.semua;
  String _selectedLocker = 'Semua Locker';
  late Stream<QuerySnapshot<Map<String, dynamic>>> _stream = _open();

  int? _totalAllowed;
  int? _totalDenied;
  String? _lastFirstId;

  @override
  void initState() {
    super.initState();
    _loadTotals();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _goToPage(int page) {
    setState(() => _page = page);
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
        _totalAllowed = a.count ?? 0;
        _totalDenied = d.count ?? 0;
      });
    } catch (_) {}
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> _open() {
    return FirebaseFirestore.instance
        .collection('locker-activity')
        .orderBy('waktu', descending: true)
        .limit(_limit)
        .snapshots();
  }

  void _loadMore() {
    setState(() {
      _limit += _step;
      _stream = _open();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: SLEmpty(
              icon: Icons.error_outline_rounded,
              title: 'Gagal memuat riwayat',
              subtitle: 'Periksa koneksi atau konfigurasi Firestore.',
            ),
          );
        }
        if (!snapshot.hasData) {
          return Center(child: CircularProgressIndicator(color: p.accent));
        }

        final docs = snapshot.data!.docs;
        final all = docs.map((d) => d.data()).toList();
        final diizinkan = _totalAllowed ??
            all.where((d) => d['hasilAkses'] == 'DIIZINKAN').length;
        final ditolak = _totalDenied ??
            all.where((d) => d['hasilAkses'] == 'DITOLAK').length;

        if (docs.isNotEmpty && docs.first.id != _lastFirstId) {
          _lastFirstId = docs.first.id;
          WidgetsBinding.instance.addPostFrameCallback((_) => _loadTotals());
        }

        final lockers = all
            .map((d) => (d['idLocker'] ?? '').toString().trim())
            .where((id) => id.isNotEmpty && id != '-')
            .toSet()
            .toList()
          ..sort();

        final shown = all.where((d) {
          final idLocker = (d['idLocker'] ?? '').toString();
          if (_selectedLocker != 'Semua Locker' && idLocker != _selectedLocker) {
            return false;
          }
          if (_filter == _Filter.diizinkan) return d['hasilAkses'] == 'DIIZINKAN';
          if (_filter == _Filter.ditolak) return d['hasilAkses'] == 'DITOLAK';
          return true;
        }).toList();

        final totalPages =
            shown.isEmpty ? 1 : (shown.length / _pageSize).ceil();
        final page = _page.clamp(1, totalPages).toInt();
        final start = (page - 1) * _pageSize;
        final end = start + _pageSize > shown.length
            ? shown.length
            : start + _pageSize;
        final pageItems = shown.sublist(start, end);

        return ListView(
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            SLHeader(
              title: 'Riwayat',
              caption: '${all.length} terbaru',
              showThemeToggle: true,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: SLStat(
                    icon: Icons.check_rounded,
                    value: '$diizinkan',
                    title: 'Diizinkan',
                    color: p.ok,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SLStat(
                    icon: Icons.block_rounded,
                    value: '$ditolak',
                    title: 'Ditolak',
                    color: p.danger,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (lockers.isNotEmpty)
              DropdownButtonFormField<String>(
                initialValue: lockers.contains(_selectedLocker)
                    ? _selectedLocker
                    : 'Semua Locker',
                decoration: slInput(context,
                    label: 'Filter locker', icon: Icons.meeting_room_outlined),
                dropdownColor: p.surfaceSolid,
                style: p.body,
                items: [
                  const DropdownMenuItem(
                      value: 'Semua Locker', child: Text('Semua Locker')),
                  ...lockers
                      .map((id) => DropdownMenuItem(value: id, child: Text(id))),
                ],
                onChanged: (v) => setState(() {
                  _selectedLocker = v ?? 'Semua Locker';
                  _page = 1;
                }),
              ),
            const SizedBox(height: 12),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  SLChip(
                      label: 'Semua',
                      selected: _filter == _Filter.semua,
                      onTap: () => setState(() {
                            _filter = _Filter.semua;
                            _page = 1;
                          })),
                  const SizedBox(width: 10),
                  SLChip(
                      label: 'Diizinkan',
                      selected: _filter == _Filter.diizinkan,
                      onTap: () => setState(() {
                            _filter = _Filter.diizinkan;
                            _page = 1;
                          })),
                  const SizedBox(width: 10),
                  SLChip(
                      label: 'Ditolak',
                      selected: _filter == _Filter.ditolak,
                      onTap: () => setState(() {
                            _filter = _Filter.ditolak;
                            _page = 1;
                          })),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (shown.isEmpty)
              const SLEmpty(
                icon: Icons.history_rounded,
                title: 'Belum ada catatan',
                subtitle: 'Aktivitas akses locker akan tampil di sini.',
              )
            else ...[
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 10),
                child: Text(
                  'Menampilkan ${start + 1}–$end dari ${shown.length} catatan',
                  style: p.caption,
                ),
              ),
              ...pageItems.map((d) => _HistoryCard(data: d)),
              if (totalPages > 1) ...[
                const SizedBox(height: 6),
                SLPager(
                  page: page,
                  totalPages: totalPages,
                  onPage: _goToPage,
                ),
              ],
            ],
            if (docs.length >= _limit) ...[
              const SizedBox(height: 10),
              SLGhostButton(label: 'Muat lebih banyak', onPressed: _loadMore),
            ],
          ],
        );
      },
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final Map<String, dynamic> data;
  const _HistoryCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    final hasil = (data['hasilAkses'] ?? '').toString();
    final allowed = hasil == 'DIIZINKAN';
    final denied = hasil == 'DITOLAK';
    final color = allowed ? p.ok : (denied ? p.danger : p.textDim);
    final label = allowed ? 'Diizinkan' : (denied ? 'Ditolak' : 'Tidak diketahui');

    final nama = (data['namaSantri'] ?? 'Tidak diketahui').toString();
    final locker = (data['idLocker'] ?? '-').toString();
    final fp = (data['idFingerprint'] ?? '-').toString();
    final ket = (data['keterangan'] ?? '').toString().trim();
    final waktu = data['waktu'];
    final waktuTeks =
        waktu is Timestamp ? slDateTime(waktu.toDate()) : 'Waktu tidak tersedia';

    return SLGlass(
      margin: const EdgeInsets.only(bottom: 10),
      radius: 22,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SLIconCircle(
              allowed ? Icons.check_rounded : Icons.block_rounded,
              color: color,
              size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$locker · $nama',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: p.title.copyWith(fontSize: 15)),
                const SizedBox(height: 2),
                Text('$waktuTeks · $fp', style: p.caption),
                if (ket.isNotEmpty && ket != '-') ...[
                  const SizedBox(height: 2),
                  Text(ket, style: p.caption),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          SLPill(label, color: color),
        ],
      ),
    );
  }
}
