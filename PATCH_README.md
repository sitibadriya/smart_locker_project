# Patch tampilan: kondisi perangkat & koneksi (hasil uji U1-U7)

Hanya lapisan tampilan. TIDAK diubah: repositories/, services/, models/,
firebase_options.dart, firestore.rules, ESP32, notifier, firmware.
Tidak ada penulisan baru ke Firestore.

Cara pasang: salin folder lib/ di zip ini menimpa lib/ proyek (struktur sama),
lalu jalankan `flutter analyze` dan `flutter run`.

File baru:   lib/widgets/common/sl_device_health.dart
File diubah: sl_kit.dart, sl_actions.dart (hanya teks), mobile_controls.dart,
             mobile_dashboard_screen.dart, mobile_beranda_view.dart,
             mobile_system_screen.dart, web_system_screen.dart,
             web_dashboard_screen.dart, web_locker_screen.dart,
             locker_detail_screen.dart (hanya warna pill)

Perilaku:
- Status pintu selain TERBUKA/TERTUTUP tampil "Tidak diketahui" (bukan "Tertutup").
- Field opsional `lastSeen` (Timestamp). Bila ada: <90 dtk Online, 90 dtk-5 mnt
  "Terakhir aktif X lalu" (kuning), >5 mnt "Offline sejak HH.mm" (merah) dan
  status pintu "Tidak diketahui". Bila belum ada: tidak menampilkan Online/Offline palsu;
  halaman Status Sistem menulis "Detak perangkat belum dikirim".
- remoteCommand masih UNLOCK: "Menunggu perangkat..." (<30 dtk), lalu
  "Perangkat belum merespons" (>=30 dtk). Tombol Buka mati selama itu.
- HP/browser offline (isFromCache) atau perintah masih antre di HP
  (hasPendingWrites): tombol Buka diganti panel "Tidak ada koneksi".
- Status Sistem: kartu besar jadi "Server terhubung" + kondisi perangkat per locker.

Batas yang diketahui:
- Offline/data lama sungguhan butuh firmware menulis `lastSeen` (aturan Firestore
  yang sudah dipublish sudah mengizinkan). Tanpa itu hanya deteksi perintah macet.
- Umur data dihitung dari jam HP; jam HP yang salah bisa menggeser status.
- Deteksi HP offline butuh beberapa detik sampai Firestore menyadari koneksi putus.
- Perintah yang sudah terlanjur antre/tersimpan tidak bisa dibatalkan dari tampilan.
