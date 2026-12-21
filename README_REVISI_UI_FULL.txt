SMART LOCKER — REVISI UI WEB + MOBILE, LIGHT + DARK

Basis kode: paket lib(5) yang sebelumnya tersedia dan lapisan revisi tema dari workfull.

Perubahan dalam paket ini:
- Web AppTheme memiliki Light dan Dark Theme dengan palet navy/biru yang konsisten.
- Mobile MobileTheme memiliki Light dan Dark Theme terpisah dari Web.
- Tipografi Plus Jakarta Sans dipertahankan.
- Komponen Material utama (card, input, app bar, divider, tabel, snackbar, popup) mengikuti ColorScheme tema aktif.
- Pilihan tema lokal melalui ThemeController (Terang/Gelap/Ikuti perangkat) tetap memakai SharedPreferences, bukan Firestore.
- Layout Web mempertahankan sidebar navy, navigasi role-based, header, notifikasi browser, dan logout; warna konten/header mengikuti tema.
- Layout Mobile memilih tema berdasarkan brightness dan mempertahankan tab/halaman serta pembatasan role yang ada.
- Tidak mengubah Firebase Auth, Firestore repositories/queries, FCM, perintah fingerprint, remote unlock, reset/ganti pemilik, atau kode ESP32.

PENTING / BATASAN VERIFIKASI:
- Sebagian layar lama masih memakai konstanta warna langsung (AppColors/MobileColors/Colors.white). Karena itu perubahan ini memperluas tema global dan komponen Material, tetapi belum dapat dijamin pixel-perfect untuk setiap widget pada seluruh artboard referensi. Widget yang menanam warna secara langsung tetap perlu penyesuaian spesifik dan verifikasi visual di browser/perangkat.
- Flutter/Dart SDK tidak tersedia pada lingkungan penyusunan ini, sehingga flutter analyze/build tidak dapat dijalankan di sini. Jangan anggap paket sudah lolos build.
- Uji pada komputer pengembang: flutter pub get; flutter analyze; flutter run -d chrome; lalu build/run Android.
- Uji login Admin/Pembina Rayon dan Sarpras, navigasi role, pilihan tema, notifikasi, enrollment fingerprint, remote unlock, reset/ganti pemilik, riwayat, serta status sensor.
- Penguncian tetap berdasarkan sensor pintu, bukan timer aplikasi.
