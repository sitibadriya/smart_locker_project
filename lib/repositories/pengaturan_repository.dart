import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/pengaturan.dart';

/// Akses dokumen `pengaturan/umum`.
///
/// Nilai yang sah terakhir disimpan di [terakhir] (memori) dan di
/// penyimpanan lokal browser. Jika internet putus, pembacaan gagal, atau
/// halaman dibuka ulang tanpa internet, tampilan tetap memakai nilai sah
/// terakhir itu, bukan nilai kosong.
class PengaturanRepository {
  PengaturanRepository._();
  static final PengaturanRepository instance = PengaturanRepository._();

  static const String koleksi = 'pengaturan';
  static const String dokumen = 'umum';
  static const String _prefix = 'pengaturan.';

  Pengaturan _terakhir = Pengaturan.bawaan();
  Pengaturan get terakhir => _terakhir;

  /// True setelah nilai dari server diterima di sesi ini; nilai simpanan
  /// lokal tidak boleh menimpa nilai server yang lebih baru.
  bool _sudahDariServer = false;
  bool _lokalDimuat = false;

  DocumentReference<Map<String, dynamic>> get _ref =>
      FirebaseFirestore.instance.collection(koleksi).doc(dokumen);

  /// Memuat nilai sah terakhir dari penyimpanan lokal (sekali per sesi).
  Future<void> _muatLokal() async {
    if (_lokalDimuat) return;
    _lokalDimuat = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = <String, dynamic>{};
      for (final s in Pengaturan.daftar) {
        final v = prefs.getInt('$_prefix${s.key}');
        if (v != null) data[s.key] = v;
      }
      // Belum pernah tersimpan: biarkan nilai bawaan.
      if (data.length != Pengaturan.daftar.length) return;
      if (!_sudahDariServer) _terakhir = Pengaturan.fromMap(data);
    } catch (_) {
      // Penyimpanan lokal tidak tersedia: tetap pakai nilai di memori.
    }
  }

  Future<void> _simpanLokal(Pengaturan p) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final s in Pengaturan.daftar) {
        await prefs.setInt('$_prefix${s.key}', p[s.key]);
      }
    } catch (_) {}
  }

  /// Stream baru tiap dipanggil (aman dipakai banyak widget). Peristiwa
  /// pertama selalu nilai sah terakhir (lokal atau bawaan), jadi tampilan
  /// tidak menunggu server.
  Stream<Pengaturan> watch() async* {
    await _muatLokal();
    yield _terakhir;
    yield* _ref.snapshots().transform(
          StreamTransformer<DocumentSnapshot<Map<String, dynamic>>,
              Pengaturan>.fromHandlers(
            handleData: (snap, sink) {
              if (snap.exists) {
                _terakhir = Pengaturan.fromMap(snap.data());
                _sudahDariServer = true;
                _simpanLokal(_terakhir);
              }
              sink.add(_terakhir);
            },
            handleError: (error, stack, sink) => sink.add(_terakhir),
          ),
        );
  }

  /// Menyimpan semua nilai. Diperiksa ulang di sini walau form sudah
  /// memeriksa; Security Rules memeriksa untuk ketiga kalinya di server.
  Future<void> simpan(
    Map<String, int> nilai, {
    required String nama,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('Belum masuk. Silakan login lagi.');
    }
    for (final s in Pengaturan.daftar) {
      final v = nilai[s.key];
      if (v == null || v < s.min || v > s.max) {
        throw ArgumentError('Nilai "${s.judul}" tidak sah.');
      }
    }
    final silang = Pengaturan.validasiSilang(nilai);
    if (silang != null) throw ArgumentError(silang);

    await _ref
        .set(
          {
            ...nilai,
            'diubahOleh': nama,
            'diubahUid': user.uid,
            'diubahPada': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        )
        .timeout(const Duration(seconds: 10));
  }
}
