import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide LockState;

import '../../../core/theme/sl_palette.dart';
import '../../../widgets/common/sl_kit.dart';

/// Notifikasi dalam aplikasi: akses DITOLAK dari `locker-activity`
/// (daftar dikirim oleh MobileLayout, tidak ada koneksi baru di sini).
class MobileNotifikasiScreen extends StatelessWidget {
  final List<Map<String, dynamic>> events;
  final VoidCallback onBack;

  const MobileNotifikasiScreen({
    super.key,
    required this.events,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        SLHeader(
          title: 'Notifikasi',
          caption: 'Peringatan keamanan',
          onBack: onBack,
        ),
        const SizedBox(height: 18),
        if (events.isEmpty)
          const SLEmpty(
            icon: Icons.notifications_none_rounded,
            title: 'Belum ada peringatan',
            subtitle: 'Akses yang ditolak akan muncul di sini.',
          )
        else
          ...events.map((e) {
            final nama = (e['namaSantri'] ?? 'Tidak diketahui').toString();
            final locker = (e['idLocker'] ?? '-').toString();
            final ket = (e['keterangan'] ?? '').toString().trim();
            final waktu = e['waktu'];
            final waktuTeks = waktu is Timestamp ? slDateTime(waktu.toDate()) : '';
            return SLGlass(
              margin: const EdgeInsets.only(bottom: 10),
              radius: 22,
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SLIconCircle(Icons.block_rounded, color: p.danger, size: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Akses ditolak',
                            style: p.title.copyWith(fontSize: 15)),
                        const SizedBox(height: 2),
                        Text(
                          'Locker $locker${waktuTeks.isEmpty ? '' : ' · $waktuTeks'}',
                          style: p.caption,
                        ),
                        if (nama != 'Tidak diketahui' ||
                            (ket.isNotEmpty && ket != '-')) ...[
                          const SizedBox(height: 2),
                          Text(
                            [
                              if (nama != 'Tidak diketahui') nama,
                              if (ket.isNotEmpty && ket != '-') ket,
                            ].join(' · '),
                            style: p.caption,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }
}
