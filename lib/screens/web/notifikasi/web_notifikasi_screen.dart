import 'package:flutter/material.dart';

import '../../../widgets/common/sl_notification_center.dart';
import '../../../widgets/common/sl_table.dart';

/// Halaman Notifikasi web: status izin/pendaftaran + semua kejadian.
class WebNotifikasiScreen extends StatelessWidget {
  const WebNotifikasiScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const WebPage(children: [SLNotificationCenter()]);
  }
}
