# Pengaturan web (P14) — hanya web

File BARU (salin ke lib/):
- models/pengaturan.dart
- repositories/pengaturan_repository.dart
- widgets/common/pengaturan_builder.dart
- screens/web/pengaturan/web_pengaturan_screen.dart

File DIUBAH (timpa):
- widgets/common/sl_device_health.dart  (hanya menambah parameter opsional + 3 fungsi baru; mobile tetap sama)
- screens/web/dashboard/web_dashboard_screen.dart
- screens/web/system/web_system_screen.dart
- layouts/web_layout.dart  (menu "Pengaturan" di sidebar)

Folder mobile, firmware, notifier, dan koneksi Firebase TIDAK diubah.

Langkah:
1. Tempel isi ATURAN_FIRESTORE_pengaturan.txt ke firestore.rules lalu Publish.
2. flutter pub get && flutter analyze   (belum dijalankan; di sini tidak ada Flutter SDK)
3. Jalankan web, login Admin -> menu Pengaturan.

Uji cepat:
- Kosongkan isian / ketik "abc" / isi 9999 -> muncul pesan merah, tidak tersimpan.
- Isi "batas mati" lebih kecil dari "batas data lama" -> ditolak.
- Login Sarpras -> kolom nilai terkunci, tombol Simpan tidak ada.
- Simpan nilai sah -> dokumen pengaturan/umum muncul di Firestore.

Catatan: tes "matikan perangkat -> Perangkat tidak aktif" baru bisa jalan
kalau firmware menulis field lastSeen di locker-config (sekarang belum).
Pengaturan 3 dan 4 baru berlaku setelah firmware / notifier membacanya.
