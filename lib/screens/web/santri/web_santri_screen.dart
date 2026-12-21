import 'package:flutter/material.dart' hide LockState;

import '../../../core/theme/sl_palette.dart';
import '../../../models/santri.dart';
import '../../../repositories/fingerprint_repository.dart';
import '../../../widgets/common/sl_actions.dart';
import '../../../widgets/common/sl_kit.dart';
import '../../../widgets/common/sl_table.dart';
import '../../shared/fingerprint_enrollment_screen.dart';

class WebSantriScreen extends StatefulWidget {
  const WebSantriScreen({super.key});

  @override
  State<WebSantriScreen> createState() => _WebSantriScreenState();
}

class _WebSantriScreenState extends State<WebSantriScreen> {
  late final Stream<List<Santri>> _stream =
      FingerprintRepository().watchSantriAktif();
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return StreamBuilder<List<Santri>>(
      stream: _stream,
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(
              child: Text('Gagal memuat data santri:\n${snap.error}',
                  style: p.body, textAlign: TextAlign.center));
        }
        final q = _query.toLowerCase();
        final list = (snap.data ?? const <Santri>[])
            .where((s) =>
                s.nama.toLowerCase().contains(q) ||
                s.idSantri.toLowerCase().contains(q))
            .toList();

        return WebPage(
          children: [
            LayoutBuilder(builder: (context, c) {
              final search = TextField(
                onChanged: (v) => setState(() => _query = v.trim()),
                style: p.body,
                cursorColor: p.accent,
                decoration: slInput(context,
                    hint: 'Cari nama atau ID santri',
                    icon: Icons.search_rounded),
              );
              final add = SLPrimaryButton(
                label: 'Tambah santri',
                icon: Icons.add_rounded,
                onPressed: () => SLActions.santriForm(context),
              );
              // Layar sempit: pencarian di atas, tombol di bawah (selebar penuh).
              if (c.maxWidth < 560) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [search, const SizedBox(height: 12), add],
                );
              }
              return Row(
                children: [
                  Expanded(child: search),
                  const SizedBox(width: 14),
                  SizedBox(width: 190, child: add),
                ],
              );
            }),
            const SizedBox(height: 16),
            SLTable(
              headers: const [
                'Nama',
                'ID / NIS',
                'Locker',
                'Fingerprint',
                'Status',
                'Aksi'
              ],
              flex: const [3, 2, 1, 3, 1, 2],
              empty: Text(
                  snap.connectionState == ConnectionState.waiting
                      ? 'Memuat…'
                      : 'Belum ada santri aktif',
                  style: p.label),
              rows: [
                for (final s in list)
                  <Widget>[
                    SLCell(s.nama, strong: true),
                    SLCell(s.idSantri),
                    SLSantriLocker(
                      idSantri: s.idSantri,
                      builder: (context, l) =>
                          SLCell(l == '-' ? '-' : l),
                    ),
                    SLFingerprintCount(
                      idSantri: s.idSantri,
                      builder: (context, n) => Row(
                        children: [
                          Expanded(
                              child: SLProgress(
                                  value: n / 5,
                                  color: n >= 5 ? p.ok : p.accent)),
                          const SizedBox(width: 10),
                          Text('$n / 5', style: p.caption),
                          const SizedBox(width: 12),
                        ],
                      ),
                    ),
                    SLPill(s.statusAktif ? 'Aktif' : 'Nonaktif',
                        color: s.statusAktif ? p.ok : p.danger),
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Edit santri',
                          onPressed: () =>
                              SLActions.santriForm(context, santri: s),
                          icon: Icon(Icons.edit_outlined,
                              color: p.textDim, size: 20),
                        ),
                        SLFingerprintCount(
                          idSantri: s.idSantri,
                          builder: (context, n) => IconButton(
                            tooltip: n >= 5
                                ? 'Fingerprint lengkap'
                                : 'Daftarkan finger',
                            onPressed: n >= 5
                                ? null
                                : () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            FingerprintEnrollmentScreen(
                                                santri: s),
                                      ),
                                    ),
                            icon: Icon(Icons.fingerprint_rounded,
                                color: n >= 5 ? p.ok : p.accent, size: 22),
                          ),
                        ),
                      ],
                    ),
                  ],
              ],
            ),
          ],
        );
      },
    );
  }
}
