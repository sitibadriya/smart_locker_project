import 'package:flutter/material.dart' hide LockState;

import '../../../core/theme/sl_palette.dart';
import '../../../models/santri.dart';
import '../../../repositories/fingerprint_repository.dart';
import '../../../widgets/common/sl_actions.dart';
import '../../../widgets/common/sl_kit.dart';
import '../../shared/fingerprint_enrollment_screen.dart';

/// Halaman Santri. Daftar dari FingerprintRepository.watchSantriAktif(),
/// tambah/edit ke koleksi `santri`, pendaftaran fingerprint lewat
/// FingerprintEnrollmentScreen (alur lama).
class MobileSantriScreen extends StatefulWidget {
  const MobileSantriScreen({super.key});

  @override
  State<MobileSantriScreen> createState() => _MobileSantriScreenState();
}

class _MobileSantriScreenState extends State<MobileSantriScreen> {
  late final Stream<List<Santri>> _stream =
      FingerprintRepository().watchSantriAktif();
  final TextEditingController _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: SLFab(
        tooltip: 'Tambah santri',
        onPressed: () => SLActions.santriForm(context),
      ),
      body: StreamBuilder<List<Santri>>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: p.accent));
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Gagal memuat data santri:\n${snapshot.error}',
                    textAlign: TextAlign.center, style: p.body),
              ),
            );
          }

          final all = snapshot.data ?? [];
          final q = _query.toLowerCase();
          final list = all
              .where((s) =>
                  s.nama.toLowerCase().contains(q) ||
                  s.idSantri.toLowerCase().contains(q))
              .toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
            children: [
              SLHeader(
                  title: 'Santri',
                  caption: '${all.length} aktif',
                  showThemeToggle: true),
              const SizedBox(height: 16),
              TextField(
                controller: _search,
                onChanged: (v) => setState(() => _query = v.trim()),
                style: p.body,
                cursorColor: p.accent,
                decoration: slInput(
                  context,
                  hint: 'Cari nama atau ID',
                  icon: Icons.search_rounded,
                  suffix: _query.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _search.clear();
                            setState(() => _query = '');
                          },
                          icon: Icon(Icons.close_rounded, color: p.textDim),
                        ),
                ),
              ),
              const SizedBox(height: 16),
              if (list.isEmpty)
                SLEmpty(
                  icon: _query.isNotEmpty
                      ? Icons.search_off_rounded
                      : Icons.groups_outlined,
                  title: _query.isNotEmpty
                      ? 'Santri tidak ditemukan'
                      : 'Belum ada santri aktif',
                  subtitle: _query.isNotEmpty
                      ? 'Coba gunakan nama atau ID lain.'
                      : 'Tekan + untuk menambahkan santri.',
                ),
              ...list.map((s) => _SantriCard(santri: s)),
            ],
          );
        },
      ),
    );
  }
}

class _SantriCard extends StatelessWidget {
  final Santri santri;
  const _SantriCard({required this.santri});

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return SLGlass(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SLIconCircle(Icons.person_rounded, size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(santri.nama,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: p.title.copyWith(fontSize: 17)),
                    const SizedBox(height: 2),
                    Text(santri.idSantri, style: p.caption),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Edit santri',
                onPressed: () => SLActions.santriForm(context, santri: santri),
                icon: Icon(Icons.edit_outlined, color: p.textDim),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: p.divider),
          SLSantriLocker(
            idSantri: santri.idSantri,
            builder: (context, locker) => SLInfoRow(
              'Locker',
              locker == '-' ? 'Belum ada' : locker,
              valueColor: locker == '-' ? p.warn : p.text,
            ),
          ),
          SLFingerprintCount(
            idSantri: santri.idSantri,
            builder: (context, n) {
              final full = n >= 5;
              final accent = full ? p.ok : p.accent;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('Fingerprint', style: p.label),
                      const Spacer(),
                      Text('$n / 5',
                          style: p.body.copyWith(
                              fontWeight: FontWeight.w800, color: accent)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SLProgress(value: n / 5, color: accent),
                  const SizedBox(height: 14),
                  SLGhostButton(
                    height: 46,
                    icon: full
                        ? Icons.check_circle_outline_rounded
                        : Icons.fingerprint_rounded,
                    label: full ? 'Fingerprint lengkap' : 'Daftarkan finger',
                    color: full ? p.ok : p.accent,
                    onPressed: full
                        ? null
                        : () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    FingerprintEnrollmentScreen(santri: santri),
                              ),
                            ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
