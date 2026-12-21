# Patch notifikasi (tampilan saja)

Tidak diubah: notifier.py, firmware ESP32, firestore.rules, repositories/,
notification_service.dart, notification_history_service.dart.
Tidak ada penulisan baru ke Firestore (kecuali tanda "dibaca" lewat
NotificationHistoryService yang sudah ada).

Pasang: salin folder lib/ ke proyek (menimpa), lalu `flutter analyze`.
Patch ini berdiri di atas patch status perangkat sebelumnya.

Baru:
- services/notification_health.dart        (cek izin + token terdaftar, baca saja)
- widgets/common/sl_notification_gate.dart  (layar izin sebelum aplikasi dibuka)
- widgets/common/sl_notification_host.dart  (banner notifikasi baru saat app terbuka)
- widgets/common/sl_notification_center.dart(status + daftar semua kejadian)
- screens/web/notifikasi/web_notifikasi_screen.dart
Diubah:
- layouts/web_auth_gate.dart, layouts/mobile_auth_gate.dart (bungkus gate + host)
- layouts/web_layout.dart (menu Notifikasi), layouts/mobile_layout.dart (lonceng
  ikut menghitung BAHAYA dan PERINGATAN)
- screens/mobile/notifikasi/mobile_notifikasi_screen.dart
