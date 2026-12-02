# Struktur `lib`

```
lib/
├── main.dart                  Titik masuk; memilih web atau mobile (kIsWeb)
├── firebase_options.dart      Dibuat FlutterFire, jangan dipindah
│
├── core/theme/                Palet warna, tema, dan pengatur tema terang/gelap
├── models/                    Model data (Santri)
├── repositories/              Akses Firestore: locker, fingerprint
├── services/                  Auth dan notifikasi (FCM)
│
├── layouts/                   Kerangka halaman + gerbang login per platform
│   ├── web_*                  Sidebar web
│   └── mobile_*               Dock bawah / navigasi samping mobile
│
├── screens/
│   ├── web/<fitur>/           Layar khusus web
│   ├── mobile/<fitur>/        Layar khusus mobile (tampilan sendiri, bukan web diperkecil)
│   └── shared/                Layar yang dipakai web dan mobile
│
└── widgets/
    ├── common/                Komponen bersama (SL*: kartu, tombol, dialog, tabel)
    └── mobile/                Komponen khusus mobile (dock, tombol buka, daftar tautan)
```

Aturan singkat:
- Tampilan baru: `screens/<platform>/<fitur>/<platform>_<fitur>_screen.dart`.
- Logika data (Firestore, ESP32, notifikasi) hanya di `repositories/` dan `services/`.
- Komponen yang dipakai dua platform masuk `widgets/common/`, bukan disalin.
