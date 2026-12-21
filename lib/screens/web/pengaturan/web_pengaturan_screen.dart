import 'dart:async';

import 'package:flutter/material.dart' hide LockState;

import '../../../core/theme/sl_palette.dart';
import '../../../models/pengaturan.dart';
import '../../../repositories/pengaturan_repository.dart';
import '../../../services/auth_service.dart';
import '../../../widgets/common/sl_kit.dart';
import '../../../widgets/common/sl_table.dart';

/// Pengaturan web: ambang batas yang dipakai dasbor (status perangkat).
/// Hanya Admin / Pembina Rayon yang bisa menyimpan; Sarpras hanya melihat.
class WebPengaturanScreen extends StatefulWidget {
  final AppUserProfile profile;
  const WebPengaturanScreen({super.key, required this.profile});

  @override
  State<WebPengaturanScreen> createState() => _WebPengaturanScreenState();
}

class _WebPengaturanScreenState extends State<WebPengaturanScreen> {
  final _repo = PengaturanRepository.instance;
  late final Map<String, TextEditingController> _c = {
    for (final s in Pengaturan.daftar) s.key: TextEditingController(),
  };
  final Map<String, String?> _err = {};
  String? _errSilang;
  StreamSubscription<Pengaturan>? _sub;
  late Pengaturan _current = _repo.terakhir;
  bool _saving = false;

  bool get _canEdit => widget.profile.role == AppRole.admin;

  @override
  void initState() {
    super.initState();
    _isi(_current);
    _sub = _repo.watch().listen((p) {
      if (!mounted) return;
      setState(() {
        final sedangDiubah = _dirty;
        _current = p;
        if (!sedangDiubah) _isi(p);
      });
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _isi(Pengaturan p) {
    for (final s in Pengaturan.daftar) {
      _c[s.key]!.text = '${p[s.key]}';
    }
  }

  bool get _dirty => Pengaturan.daftar
      .any((s) => _c[s.key]!.text.trim() != '${_current[s.key]}');

  void _bawaan() {
    setState(() {
      _err.clear();
      _errSilang = null;
      for (final s in Pengaturan.daftar) {
        _c[s.key]!.text = '${s.bawaan}';
      }
    });
  }

  Future<void> _simpan() async {
    final nilai = <String, int>{};
    final galat = <String, String?>{};
    for (final s in Pengaturan.daftar) {
      final e = Pengaturan.validasi(s, _c[s.key]!.text);
      if (e != null) {
        galat[s.key] = e;
      } else {
        nilai[s.key] = int.parse(_c[s.key]!.text.trim());
      }
    }
    final silang = galat.isEmpty ? Pengaturan.validasiSilang(nilai) : null;
    setState(() {
      _err
        ..clear()
        ..addAll(galat);
      _errSilang = silang;
    });
    if (galat.isNotEmpty || silang != null) return;

    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _repo.simpan(nilai, nama: widget.profile.name);
      messenger.showSnackBar(
        const SnackBar(content: Text('Pengaturan tersimpan.')),
      );
    } on TimeoutException {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
              'Server belum membalas. Periksa koneksi, lalu cek nilainya.'),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Gagal menyimpan: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _tanggal(DateTime t) {
    String d(int n) => n.toString().padLeft(2, '0');
    return '${d(t.day)}/${d(t.month)}/${t.year} ${d(t.hour)}.${d(t.minute)}';
  }

  Widget _berlaku(SLPalette p, PengaturanBerlaku b) {
    switch (b) {
      case PengaturanBerlaku.web:
        return SLPill('Dasbor web', color: p.ok);
      case PengaturanBerlaku.perangkat:
        return SLPill('ESP32 (firmware)', color: p.warn);
      case PengaturanBerlaku.notifikasi:
        return SLPill('Notifikasi', color: p.warn);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    final dirty = _dirty;
    final oleh = _current.diubahOleh;
    final pada = _current.diubahPada;

    return WebPage(
      children: [
        SLGlass(
          padding: EdgeInsets.all(
              MediaQuery.sizeOf(context).width < 600 ? 16 : 22),
          child: Row(
            children: [
              SLIconCircle(Icons.tune_rounded, size: 56),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Ambang batas sistem', style: p.h2),
                    const SizedBox(height: 4),
                    Text(
                      _canEdit
                          ? 'Ubah nilai lalu tekan Simpan. Jika internet '
                              'putus, dasbor tetap memakai nilai sah '
                              'terakhir.'
                          : 'Hanya Admin / Pembina Rayon yang dapat menyimpan '
                              'perubahan. Kamu hanya bisa melihat.',
                      style: p.label,
                    ),
                  ],
                ),
              ),
              if (!_canEdit) SLPill('Hanya baca', color: p.textDim),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SLTable(
          headers: const ['Pengaturan', 'Nilai', 'Rentang sah', 'Berlaku di'],
          flex: const [5, 3, 2, 3],
          rows: [
            for (final s in Pengaturan.daftar)
              <Widget>[
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.judul,
                          style: p.body.copyWith(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(s.keterangan, style: p.caption),
                    ],
                  ),
                ),
                SizedBox(
                  width: 190,
                  child: TextField(
                    controller: _c[s.key],
                    enabled: _canEdit && !_saving,
                    keyboardType: TextInputType.number,
                    cursorColor: p.accent,
                    style: p.body,
                    onChanged: (_) => setState(() {
                      _err.remove(s.key);
                      _errSilang = null;
                    }),
                    decoration: slInput(context, hint: '${s.bawaan}').copyWith(
                      suffixText: s.satuan,
                      errorText: _err[s.key],
                      errorMaxLines: 4,
                    ),
                  ),
                ),
                SLCell('${s.min}–${s.max} ${s.satuan}'),
                _berlaku(p, s.berlaku),
              ],
          ],
        ),
        if (_errSilang != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: p.danger.withAlpha(24),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              _errSilang!,
              style: p.caption
                  .copyWith(color: p.danger, fontWeight: FontWeight.w700),
            ),
          ),
        ],
        const SizedBox(height: 16),
        LayoutBuilder(builder: (context, c) {
          final info = Text(
            oleh == null || pada == null
                ? 'Belum pernah disimpan. Dipakai nilai bawaan.'
                : 'Terakhir diubah oleh $oleh, ${_tanggal(pada)}.',
            style: p.caption,
          );
          final reset = SLGhostButton(
            label: 'Kembalikan bawaan',
            height: 46,
            color: p.text,
            onPressed: _saving ? null : _bawaan,
          );
          final save = SLPrimaryButton(
            label: 'Simpan',
            height: 46,
            loading: _saving,
            onPressed: dirty ? _simpan : null,
          );

          // Layar sempit: keterangan di atas, tombol berdampingan di bawah.
          if (c.maxWidth < 560) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                info,
                if (_canEdit) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: reset),
                      const SizedBox(width: 12),
                      Expanded(child: save),
                    ],
                  ),
                ],
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: info),
              if (_canEdit) ...[
                SizedBox(width: 190, child: reset),
                const SizedBox(width: 12),
                SizedBox(width: 160, child: save),
              ],
            ],
          );
        }),
      ],
    );
  }
}
