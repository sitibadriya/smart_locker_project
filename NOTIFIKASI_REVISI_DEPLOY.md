# Migrasi notifikasi Smart Locker tanpa upgrade Blaze

## Tujuan
Python Notifier menjadi satu-satunya pengirim push FCM. Karena proyek tetap memakai Firebase Spark, jangan menjalankan `firebase deploy` untuk Cloud Functions. Cloud Function lama tidak dapat diperbarui dari paket Spark.

## Perubahan kode
- Flutter mendaftarkan token ke koleksi `python-notification-devices`.
- Python Notifier membaca token dari koleksi `python-notification-devices`.
- Cloud Function lama tetap membaca `notification-devices`.
- ESP32, `locker-activity`, fingerprint, sensor pintu, relay, dan solenoid tidak diubah.

## Urutan migrasi (jangan lompat)
1. Periksa Firestore Security Rules yang aktif di Firebase Console. Pastikan koleksi baru `python-notification-devices` dapat ditulis oleh aplikasi dengan aturan autentikasi yang sesuai. Jangan memakai aturan terbuka seperti `allow read, write: if true`.
2. Build dan jalankan Flutter versi baru pada Android dan Web. Pastikan token baru muncul di `python-notification-devices` dengan `enabled: true`.
3. Jalankan Python Notifier versi baru. Pastikan log pembacaan token berasal dari koleksi baru dan Android/Web menerima satu push per token aktif.
4. Setelah kedua platform terbukti terdaftar di koleksi baru, buka koleksi lama `notification-devices` dan ubah `enabled` menjadi `false` pada semua dokumen token lama. Jangan hapus dokumen; cukup nonaktifkan. Ini menghentikan Cloud Function lama mengirim ke token-token tersebut.
5. Tes tiga kegagalan fingerprint dalam 60 detik. Target: satu dokumen riwayat WASPADA dan satu push per perangkat aktif.

## Penting
- Jangan menonaktifkan token lama sebelum token Android dan Web baru muncul serta sudah diuji pada koleksi baru.
- Jangan deploy Cloud Functions pada Spark; perintah deploy sebelumnya gagal karena kebutuhan Blaze.
- File `functions/index.js` no-op di paket sumber hanya untuk rencana deployment jika suatu saat paket proyek di-upgrade. Perubahan itu belum aktif di Firebase karena deploy gagal.
- Security Rules belum disertakan dalam repositori yang diperiksa. Aturan untuk koleksi baru harus diverifikasi dari Firebase Console sebelum migrasi dijalankan.
- Jangan membagikan `serviceAccountKey.json`, token FCM lengkap, atau kredensial Firebase.
