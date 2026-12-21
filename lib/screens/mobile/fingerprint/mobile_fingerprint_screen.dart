import 'package:flutter/material.dart' hide LockState;

import '../../../core/theme/sl_palette.dart';
import '../../../repositories/fingerprint_repository.dart';
import '../../../widgets/common/sl_kit.dart';

/// Data sidik jari (fingerprint-mapping aktif), hanya baca.
/// Pendaftaran jari baru ada di tab Santri ("Daftarkan finger") dan di
/// detail locker.
class MobileFingerprintScreen extends StatefulWidget {
  final VoidCallback onBack;
  const MobileFingerprintScreen({super.key, required this.onBack});

  @override
  State<MobileFingerprintScreen> createState() =>
      _MobileFingerprintScreenState();
}

class _MobileFingerprintScreenState extends State<MobileFingerprintScreen> {
  late final Stream<List<Map<String, dynamic>>> _stream =
      FingerprintRepository().watchAllFingerprintMapping();

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _stream,
      builder: (context, snapshot) {
        final list = snapshot.data ?? const <Map<String, dynamic>>[];
        final aktif = list.where((e) => e['statusAktif'] == true).length;

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            SLHeader(
              title: 'Fingerprint',
              caption: 'Data sidik jari',
              onBack: widget.onBack,
              showThemeToggle: true,
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: SLStat(
                    icon: Icons.fingerprint_rounded,
                    value: '${list.length}',
                    title: 'Total',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SLStat(
                    icon: Icons.check_rounded,
                    value: '$aktif',
                    title: 'Aktif',
                    color: p.ok,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (snapshot.hasError)
              const SLEmpty(
                  icon: Icons.error_outline_rounded,
                  title: 'Gagal memuat data fingerprint')
            else if (!snapshot.hasData)
              Padding(
                padding: const EdgeInsets.all(32),
                child: Center(
                    child: CircularProgressIndicator(color: p.accent)),
              )
            else if (list.isEmpty)
              const SLEmpty(
                icon: Icons.fingerprint_rounded,
                title: 'Belum ada fingerprint',
                subtitle: 'Daftarkan lewat tab Santri.',
              )
            else
              ...list.map((f) => _FpCard(fp: f)),
          ],
        );
      },
    );
  }
}

class _FpCard extends StatelessWidget {
  final Map<String, dynamic> fp;
  const _FpCard({required this.fp});

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    final id = fp['idFingerprint']?.toString() ?? '-';
    final nama = fp['namaSantri']?.toString() ?? '-';
    final locker = fp['idLocker']?.toString() ?? '-';
    final sensor = fp['idSensor']?.toString() ?? '-';
    final aktif = fp['statusAktif'] == true;

    return SLGlass(
      margin: const EdgeInsets.only(bottom: 10),
      radius: 22,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          const SLIconCircle(Icons.fingerprint_rounded, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(id, style: p.title),
                const SizedBox(height: 2),
                Text('$nama · $locker · Sensor $sensor',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: p.caption),
              ],
            ),
          ),
          SLPill(aktif ? 'Aktif' : 'Nonaktif', color: aktif ? p.ok : p.danger),
        ],
      ),
    );
  }
}
