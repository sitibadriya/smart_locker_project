# Smart Locker Push Notification — Firebase Spark

## Arsitektur
- ESP32 menulis aktivitas ke `locker-activity`.
- Python Notifier membaca `locker-activity`, menghitung tiga kegagalan fingerprint dalam 60 detik, menyimpan riwayat ke `notifications`, dan mengirim FCM.
- Flutter menyimpan token perangkat ke `python-notification-devices`.
- Koleksi `notification-devices` adalah koleksi lama yang masih dibaca Cloud Function lama; setelah migrasi terverifikasi, token-token di koleksi lama perlu dinonaktifkan agar Cloud Function lama tidak mengirim push.

## Migrasi Spark
Ikuti `NOTIFIKASI_REVISI_DEPLOY.md`. Jangan deploy Cloud Functions pada paket Spark. Verifikasi Firestore Security Rules sebelum menggunakan koleksi baru.

## Konfigurasi Python
Letakkan `serviceAccountKey.json` secara lokal di folder notifier. Jangan commit atau membagikan file tersebut.

## Pengujian
1. Pastikan token Android dan Web terdaftar di `python-notification-devices` dengan `enabled: true`.
2. Jalankan `python notifier.py`.
3. Lakukan tiga pemindaian fingerprint tidak terdaftar dalam 60 detik.
4. Pastikan satu riwayat WASPADA tersimpan dan setiap token aktif menerima satu push.
