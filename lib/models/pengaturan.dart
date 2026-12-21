import 'package:cloud_firestore/cloud_firestore.dart';

/// Di mana sebuah pengaturan berlaku.
enum PengaturanBerlaku {
  /// Langsung dipakai tampilan web (tanpa perangkat).
  web,

  /// Dibaca ESP32 (firmware).
  perangkat,

  /// Dibaca layanan notifikasi.
  notifikasi,
}

/// Satu baris pengaturan: nama, rentang sah, dan nilai bawaan.
class PengaturanSpec {
  final String key;
  final String judul;
  final String keterangan;
  final String satuan;
  final int min;
  final int max;
  final int bawaan;
  final PengaturanBerlaku berlaku;

  const PengaturanSpec({
    required this.key,
    required this.judul,
    required this.keterangan,
    required this.satuan,
    required this.min,
    required this.max,
    required this.bawaan,
    required this.berlaku,
  });
}

/// Kumpulan pengaturan yang tersimpan di Firestore: `pengaturan/umum`.
class Pengaturan {
  static const String kDataLama = 'dataLamaDetik';
  static const String kTidakAktif = 'tidakAktifDetik';

  /// Hanya dua ambang yang dipakai dasbor web. Perangkat (ESP32) tidak
  /// membaca ambang apa pun: ia mengirim detak `lastSeen` tiap 30 detik,
  /// jadi perilakunya tidak berubah walau internet putus.
  static const List<PengaturanSpec> daftar = [
    PengaturanSpec(
      key: kDataLama,
      judul: 'Batas data dianggap lama',
      keterangan: 'Jika perangkat belum mengirim data selama ini, dasbor '
          'menampilkan "Perangkat tidak aktif" (oranye), bukan status '
          'terakhir. Perangkat mengirim data tiap 30 detik, jadi nilai '
          'terkecil yang masuk akal adalah 60 detik.',
      satuan: 'detik',
      min: 60,
      max: 600,
      bawaan: 90,
      berlaku: PengaturanBerlaku.web,
    ),
    PengaturanSpec(
      key: kTidakAktif,
      judul: 'Batas perangkat dianggap mati',
      keterangan: 'Jika data lebih lama dari ini, perangkat dianggap mati '
          '(merah, "Offline sejak ..."). Harus lebih besar dari batas di atas.',
      satuan: 'detik',
      min: 120,
      max: 3600,
      bawaan: 300,
      berlaku: PengaturanBerlaku.web,
    ),
  ];

  static PengaturanSpec spec(String key) =>
      daftar.firstWhere((s) => s.key == key);

  final Map<String, int> nilai;
  final String? diubahOleh;
  final DateTime? diubahPada;

  const Pengaturan._(this.nilai, {this.diubahOleh, this.diubahPada});

  /// Semua nilai bawaan.
  factory Pengaturan.bawaan() => Pengaturan._({
        for (final s in daftar) s.key: s.bawaan,
      });

  /// Membaca dokumen Firestore. Nilai yang rusak (kosong, bukan angka,
  /// di luar rentang) diganti nilai bawaan, jadi tampilan tidak ikut rusak.
  factory Pengaturan.fromMap(Map<String, dynamic>? data) {
    if (data == null) return Pengaturan.bawaan();
    final hasil = <String, int>{};
    for (final s in daftar) {
      final v = data[s.key];
      final n = v is num && v == v.roundToDouble() ? v.toInt() : null;
      hasil[s.key] = (n != null && n >= s.min && n <= s.max) ? n : s.bawaan;
    }
    if (validasiSilang(hasil) != null) {
      hasil[kDataLama] = spec(kDataLama).bawaan;
      hasil[kTidakAktif] = spec(kTidakAktif).bawaan;
    }
    final t = data['diubahPada'];
    return Pengaturan._(
      hasil,
      diubahOleh: data['diubahOleh']?.toString(),
      diubahPada: t is Timestamp ? t.toDate() : null,
    );
  }

  int operator [](String key) => nilai[key] ?? spec(key).bawaan;

  Duration get dataLama => Duration(seconds: this[kDataLama]);
  Duration get tidakAktif => Duration(seconds: this[kTidakAktif]);

  /// Memeriksa satu isian form. Mengembalikan pesan kesalahan, atau null
  /// jika isian sah. Menolak: kosong, huruf/simbol, dan di luar rentang.
  static String? validasi(PengaturanSpec s, String? mentah) {
    final teks = (mentah ?? '').trim();
    if (teks.isEmpty) return 'Tidak boleh kosong.';
    if (!RegExp(r'^[0-9]+$').hasMatch(teks)) {
      return 'Hanya boleh angka bulat (tanpa huruf atau tanda).';
    }
    final n = int.tryParse(teks);
    if (n == null || n < s.min || n > s.max) {
      return 'Harus antara ${s.min} dan ${s.max} ${s.satuan}.';
    }
    return null;
  }

  /// Aturan antar-isian: batas mati harus lebih besar dari batas data lama.
  static String? validasiSilang(Map<String, int> v) {
    final lama = v[kDataLama];
    final mati = v[kTidakAktif];
    if (lama != null && mati != null && mati <= lama) {
      return '"Batas perangkat dianggap mati" harus lebih besar dari '
          '"Batas data dianggap lama".';
    }
    return null;
  }
}
