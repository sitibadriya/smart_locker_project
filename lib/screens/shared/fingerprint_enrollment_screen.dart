import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide LockState;

import '../../core/theme/sl_palette.dart';
import '../../models/santri.dart';
import '../../repositories/fingerprint_repository.dart';
import '../../widgets/common/sl_background.dart';
import '../../widgets/common/sl_kit.dart';

/// Pendaftaran fingerprint (START_ENROLL). Alur dan perintah ke Firestore
/// TIDAK berubah (FingerprintRepository.mulaiEnrollment). Tambahan kecil:
/// ID perangkat dibaca dari locker-config (cadangan: pemetaan lama L01/L02),
/// dan jika santri belum punya locker, admin memilih locker yang tersedia.
class FingerprintEnrollmentScreen extends StatefulWidget {
  final Santri santri;

  const FingerprintEnrollmentScreen({super.key, required this.santri});

  @override
  State<FingerprintEnrollmentScreen> createState() =>
      _FingerprintEnrollmentScreenState();
}

class _FingerprintEnrollmentScreenState
    extends State<FingerprintEnrollmentScreen> {
  final FingerprintRepository _repository = FingerprintRepository();
  bool _isLoading = false;
  late String _lockerId = widget.santri.lockerId;

  static String? _fallbackDevice(String idLocker) {
    switch (idLocker) {
      case 'L01':
        return 'esp32-locker-01';
      case 'L02':
        return 'esp32-locker-02';
    }
    return null;
  }

  Future<String> _deviceFor(String idLocker) async {
    final doc = await FirebaseFirestore.instance
        .collection('locker-config')
        .doc(idLocker)
        .get();
    final fromDoc = (doc.data()?['idPerangkat'] ?? '').toString().trim();
    if (fromDoc.isNotEmpty) return fromDoc;
    final fb = _fallbackDevice(idLocker);
    if (fb != null) return fb;
    throw Exception('Perangkat untuk locker $idLocker belum terdaftar.');
  }

  Future<void> _mulai() async {
    if (_isLoading) return;
    if (_lockerId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih locker terlebih dahulu.')),
      );
      return;
    }
    setState(() => _isLoading = true);
    try {
      final idPerangkat = await _deviceFor(_lockerId);
      await _repository.mulaiEnrollment(
        idSantri: widget.santri.idSantri,
        namaSantri: widget.santri.nama,
        idLocker: _lockerId,
        idPerangkat: idPerangkat,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                'Perintah pendaftaran dikirim ke $idPerangkat. Tempelkan jari pada sensor di locker.')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memulai pendaftaran:\n$e')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return SLBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          foregroundColor: p.text,
          title: Text('Daftarkan finger', style: p.h2),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                SLGlass(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    children: [
                      Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                            shape: BoxShape.circle, gradient: p.gradient),
                        child: const Icon(Icons.fingerprint_rounded,
                            color: Colors.white, size: 46),
                      ),
                      const SizedBox(height: 16),
                      Text('Pendaftaran fingerprint', style: p.h2),
                      const SizedBox(height: 6),
                      Text(
                        'Daftarkan sidik jari untuk mengamankan locker santri.',
                        textAlign: TextAlign.center,
                        style: p.label,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SLGlass(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                  child: Column(
                    children: [
                      SLInfoRow('Nama santri', widget.santri.nama),
                      Divider(height: 1, color: p.divider),
                      SLInfoRow('ID santri', widget.santri.idSantri),
                      Divider(height: 1, color: p.divider),
                      if (widget.santri.lockerId.isNotEmpty)
                        SLInfoRow('Locker', widget.santri.lockerId)
                      else
                        _LockerPicker(
                          santriId: widget.santri.idSantri,
                          value: _lockerId,
                          onChanged: (v) => setState(() => _lockerId = v),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SLGlass(
                  color: p.accentSoft,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline_rounded, color: p.accent),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Setelah dimulai, ESP32 pada locker akan masuk mode '
                          'pendaftaran. Santri diminta menempelkan jari pada '
                          'sensor di locker (5 jari per sesi).',
                          style: p.body.copyWith(height: 1.5),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                SLPrimaryButton(
                  label: _isLoading ? 'Mengirim perintah...' : 'Mulai daftarkan finger',
                  icon: Icons.fingerprint_rounded,
                  loading: _isLoading,
                  onPressed: _mulai,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Pilih locker yang kosong (atau sudah milik santri ini).
class _LockerPicker extends StatelessWidget {
  final String santriId;
  final String value;
  final ValueChanged<String> onChanged;
  const _LockerPicker({
    required this.santriId,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('locker-config').snapshots(),
      builder: (context, snap) {
        final ids = (snap.data?.docs ?? const [])
            .where((d) {
              final a = (d.data()['activeSantriId'] ?? '').toString();
              return a.isEmpty || a == santriId;
            })
            .map((d) => d.id)
            .toList()
          ..sort();
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: DropdownButtonFormField<String>(
            initialValue: ids.contains(value) ? value : null,
            decoration: slInput(context,
                label: 'Pilih locker', icon: Icons.meeting_room_outlined),
            dropdownColor: p.surfaceSolid,
            style: p.body,
            items: ids
                .map((id) => DropdownMenuItem(value: id, child: Text(id)))
                .toList(),
            onChanged: (v) {
              if (v != null) onChanged(v);
            },
          ),
        );
      },
    );
  }
}
