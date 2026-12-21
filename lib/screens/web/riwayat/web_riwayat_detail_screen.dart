import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide LockState;

import '../../../core/theme/sl_palette.dart';
import '../../../widgets/common/sl_background.dart';
import '../../../widgets/common/sl_kit.dart';

/// Detail satu catatan riwayat akses (`locker-activity`).
///
/// Data dikirim dari daftar riwayat, jadi halaman ini tidak perlu membaca
/// Firestore lagi dan langsung tampil.
class WebRiwayatDetailScreen extends StatelessWidget {
  final String id;
  final Map<String, dynamic> data;

  const WebRiwayatDetailScreen({
    super.key,
    required this.id,
    required this.data,
  });

  String _teks(String key, {String kosong = '-'}) {
    final v = (data[key] ?? '').toString().trim();
    return v.isEmpty ? kosong : v;
  }

  static String _tanggalLengkap(DateTime t) {
    const hari = [
      'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu',
    ];
    const bulan = [
      'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
    ];
    return '${hari[t.weekday - 1]}, ${t.day} ${bulan[t.month - 1]} ${t.year}';
  }

  static String _jam(DateTime t) {
    String d(int n) => n.toString().padLeft(2, '0');
    return '${d(t.hour)}:${d(t.minute)}:${d(t.second)}';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.sl;

    final hasil = (data['hasilAkses'] ?? '').toString();
    final ok = hasil == 'DIIZINKAN';
    final denied = hasil == 'DITOLAK';
    final warna = ok ? p.ok : (denied ? p.danger : p.textDim);
    final ikon = ok
        ? Icons.check_rounded
        : (denied ? Icons.block_rounded : Icons.help_outline_rounded);
    final judul = ok
        ? 'Akses diizinkan'
        : (denied ? 'Akses ditolak' : 'Status tidak diketahui');

    final t = data['waktu'];
    final waktu = t is Timestamp ? t.toDate() : null;

    final nama = _teks('namaSantri', kosong: 'TIDAK_DIKENAL');
    final ket = _teks('keterangan');

    return SLBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          foregroundColor: p.text,
          title: Text('Detail Riwayat', style: p.h2),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              children: [
                // Ringkasan: ikon status, hasil akses, waktu.
                SLGlass(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 24),
                  child: Column(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: warna.withAlpha(30),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(ikon, color: warna, size: 32),
                      ),
                      const SizedBox(height: 14),
                      Text(judul, style: p.h2),
                      const SizedBox(height: 4),
                      Text(
                        waktu == null
                            ? '-'
                            : '${_tanggalLengkap(waktu)} · ${_jam(waktu)}',
                        textAlign: TextAlign.center,
                        style: p.caption,
                      ),
                      const SizedBox(height: 12),
                      SLPill(
                        ok
                            ? 'Diizinkan'
                            : (denied ? 'Ditolak' : 'Tidak diketahui'),
                        color: warna,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Siapa dan di mana.
                SLGlass(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                  child: Column(
                    children: [
                      SLInfoRow('Santri', nama),
                      Divider(height: 1, color: p.divider),
                      SLInfoRow('ID Santri', _teks('idSantri')),
                      Divider(height: 1, color: p.divider),
                      SLInfoRow('Locker', _teks('idLocker')),
                      Divider(height: 1, color: p.divider),
                      SLInfoRow('Perangkat', _teks('idPerangkat')),
                      Divider(height: 1, color: p.divider),
                      SLInfoRow('Sensor', _teks('idSensor')),
                      Divider(height: 1, color: p.divider),
                      SLInfoRow('Fingerprint', _teks('idFingerprint')),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Keterangan ditampilkan utuh (di tabel dipotong satu baris).
                SLGlass(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Keterangan', style: p.label),
                      const SizedBox(height: 8),
                      SelectableText(
                        ket,
                        style: p.body.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Center(
                  child: SelectableText('ID catatan: $id', style: p.caption),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
