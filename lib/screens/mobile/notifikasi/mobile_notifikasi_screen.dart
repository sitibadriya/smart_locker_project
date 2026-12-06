import 'package:flutter/material.dart' hide LockState;

import '../../../widgets/common/sl_kit.dart';
import '../../../widgets/common/sl_notification_center.dart';

/// Notifikasi dalam aplikasi: semua jenis kejadian (bahaya, peringatan,
/// pemulihan, info, akses ditolak) plus status koneksi notifikasi.
/// [events] tetap diterima dari MobileLayout demi kompatibilitas pemanggil;
/// daftar sekarang dibaca langsung oleh SLNotificationCenter.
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
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        SLHeader(
          title: 'Notifikasi',
          caption: 'Peringatan dan status',
          onBack: onBack,
          showThemeToggle: true,
        ),
        const SizedBox(height: 18),
        const SLNotificationCenter(),
      ],
    );
  }
}
