import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class RiwayatScreen extends StatefulWidget {
  const RiwayatScreen({super.key});

  @override
  State<RiwayatScreen> createState() => _RiwayatScreenState();
}

class _RiwayatScreenState extends State<RiwayatScreen> {
  // Mengikuti tampilan Web: konten terang, card putih, aksen navy dan teal.
  static const Color _background = Color(0xFFF4F7FB);
  static const Color _navy = Color(0xFF0B1F3A);
  static const Color _teal = Color(0xFF00897B);
  static const Color _text = Color(0xFF172033);
  static const Color _secondaryText = Color(0xFF6B7280);
  static const Color _border = Color(0xFFE7ECF3);
  static const Color _green = Color(0xFF159B69);
  static const Color _red = Color(0xFFE05252);

  String _selectedLocker = 'Semua Locker';
  String _selectedStatus = 'Semua';

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: _background,
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('locker-activity')
            .orderBy('waktu', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'Gagal memuat riwayat akses.',
                style: TextStyle(color: _text),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: _navy),
            );
          }

          final docs = snapshot.data?.docs ?? [];

          final diizinkan = docs
              .where((doc) => doc.data()['hasilAkses'] == 'DIIZINKAN')
              .length;
          final ditolak =
              docs.where((doc) => doc.data()['hasilAkses'] == 'DITOLAK').length;

          final lockers = docs
              .map((doc) => (doc.data()['idLocker'] ?? '').toString().trim())
              .where((id) => id.isNotEmpty && id != '-')
              .toSet()
              .toList()
            ..sort();

          final selectedLocker = lockers.contains(_selectedLocker)
              ? _selectedLocker
              : 'Semua Locker';

          final filteredDocs = docs.where((doc) {
            final data = doc.data();
            final locker = (data['idLocker'] ?? '').toString();
            final status = (data['hasilAkses'] ?? '').toString();

            if (selectedLocker != 'Semua Locker' && locker != selectedLocker) {
              return false;
            }
            if (_selectedStatus == 'Diizinkan' && status != 'DIIZINKAN') {
              return false;
            }
            if (_selectedStatus == 'Ditolak' && status != 'DITOLAK') {
              return false;
            }
            return true;
          }).toList();

          return LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 900;
              final horizontalPadding = isWide ? 28.0 : 18.0;

              return ListView(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  26,
                  horizontalPadding,
                  32,
                ),
                children: [
                  const Text(
                    'Aktivitas Locker',
                    style: TextStyle(
                      color: _text,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'Pantau dan telusuri catatan akses locker santri.',
                    style: TextStyle(
                      color: _secondaryText,
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 22),

                  // Ringkasan statistik menggunakan card putih seperti halaman Web lain.
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          icon: Icons.check_circle_outline_rounded,
                          label: 'Diizinkan',
                          value: '$diizinkan',
                          accent: _green,
                          iconBackground: const Color(0xFFE8F6EF),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: _StatCard(
                          icon: Icons.cancel_outlined,
                          label: 'Ditolak',
                          value: '$ditolak',
                          accent: _red,
                          iconBackground: const Color(0xFFFFEEEE),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // Kedua filter dapat dikombinasikan.
                  if (isWide)
                    Row(
                      children: [
                        Expanded(
                          child: _buildLockerFilter(
                            lockers,
                            selectedLocker,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(child: _buildStatusFilter()),
                      ],
                    )
                  else
                    Column(
                      children: [
                        _buildLockerFilter(lockers, selectedLocker),
                        const SizedBox(height: 12),
                        _buildStatusFilter(),
                      ],
                    ),
                  const SizedBox(height: 26),

                  Row(
                    children: [
                      Container(
                        width: 4,
                        height: 22,
                        decoration: BoxDecoration(
                          color: _teal,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Aktivitas Terbaru',
                          style: TextStyle(
                            color: _text,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        '${filteredDocs.length} catatan',
                        style: const TextStyle(
                          color: _secondaryText,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  if (filteredDocs.isEmpty)
                    const _EmptyHistory()
                  else
                    ...filteredDocs.map(
                      (doc) => _HistoryCard(data: doc.data()),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildLockerFilter(List<String> lockers, String selectedLocker) {
    return _FilterField(
      label: 'Locker',
      icon: Icons.meeting_room_outlined,
      child: DropdownButtonFormField<String>(
        key: ValueKey('locker-$selectedLocker-${lockers.length}'),
        initialValue: selectedLocker,
        isExpanded: true,
        decoration: const InputDecoration(
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        ),
        dropdownColor: Colors.white,
        style: const TextStyle(
          color: _text,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        icon: const Icon(Icons.keyboard_arrow_down_rounded,
            color: _secondaryText),
        items: [
          const DropdownMenuItem(
            value: 'Semua Locker',
            child: Text('Semua Locker'),
          ),
          ...lockers.map(
            (id) => DropdownMenuItem(value: id, child: Text(id)),
          ),
        ],
        onChanged: (value) {
          setState(() => _selectedLocker = value ?? 'Semua Locker');
        },
      ),
    );
  }

  Widget _buildStatusFilter() {
    return _FilterField(
      label: 'Status',
      icon: Icons.filter_list_rounded,
      child: DropdownButtonFormField<String>(
        key: ValueKey('status-$_selectedStatus'),
        initialValue: _selectedStatus,
        isExpanded: true,
        decoration: const InputDecoration(
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        ),
        dropdownColor: Colors.white,
        style: const TextStyle(
          color: _text,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        icon: const Icon(Icons.keyboard_arrow_down_rounded,
            color: _secondaryText),
        items: const [
          DropdownMenuItem(value: 'Semua', child: Text('Semua')),
          DropdownMenuItem(value: 'Diizinkan', child: Text('Diizinkan')),
          DropdownMenuItem(value: 'Ditolak', child: Text('Ditolak')),
        ],
        onChanged: (value) {
          setState(() => _selectedStatus = value ?? 'Semua');
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
    required this.iconBackground,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accent;
  final Color iconBackground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE7ECF3)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080B1F3A),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: accent, size: 23),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    color: Color(0xFF172033),
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFF6B7280),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterField extends StatelessWidget {
  const _FilterField({
    required this.label,
    required this.icon,
    required this.child,
  });

  final String label;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 5, 8, 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE7ECF3)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 19, color: const Color(0xFF64748B)),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 12, top: 3),
                  child: Text(
                    label,
                    style: const TextStyle(
                      color: Color(0xFF6B7280),
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                child,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.data});

  final Map<String, dynamic> data;

  static const Color _text = Color(0xFF172033);
  static const Color _secondaryText = Color(0xFF6B7280);
  static const Color _teal = Color(0xFF00897B);

  @override
  Widget build(BuildContext context) {
    final hasil = (data['hasilAkses'] ?? '').toString();
    final isAllowed = hasil == 'DIIZINKAN';
    final isDenied = hasil == 'DITOLAK';

    final nama = (data['namaSantri'] ?? 'Tidak diketahui').toString();
    final fingerprint = (data['idFingerprint'] ?? '-').toString();
    final locker = (data['idLocker'] ?? '-').toString();
    final idSantri = (data['idSantri'] ?? '-').toString();
    final keterangan = (data['keterangan'] ?? '-').toString();

    final waktu = data['waktu'];
    final tanggal = waktu is Timestamp ? waktu.toDate() : null;

    final tanggalTeks = tanggal == null
        ? 'Waktu tidak tersedia'
        : '${tanggal.day.toString().padLeft(2, '0')} '
            '${_namaBulan(tanggal.month)} ${tanggal.year}';

    final jamTeks = tanggal == null
        ? ''
        : '${tanggal.hour.toString().padLeft(2, '0')}:'
            '${tanggal.minute.toString().padLeft(2, '0')}';

    final warnaStatus = isAllowed
        ? const Color(0xFF159B69)
        : isDenied
            ? const Color(0xFFE05252)
            : _secondaryText;

    final latarStatus = isAllowed
        ? const Color(0xFFE8F6EF)
        : isDenied
            ? const Color(0xFFFFEEEE)
            : const Color(0xFFF0F2F5);

    final teksStatus = isAllowed
        ? 'Diizinkan'
        : isDenied
            ? 'Ditolak'
            : 'Tidak diketahui';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE7ECF3)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x070B1F3A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF0F8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.fingerprint_rounded,
                  color: Color(0xFF42658F),
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nama,
                      style: const TextStyle(
                        color: _text,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '$tanggalTeks${jamTeks.isNotEmpty ? ' • $jamTeks' : ''}',
                      style: const TextStyle(
                        color: _secondaryText,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: latarStatus,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  teksStatus,
                  style: TextStyle(
                    color: warnaStatus,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(height: 1, color: Color(0xFFE7ECF3)),
          ),
          Row(
            children: [
              Expanded(
                child: _DetailItem(
                  icon: Icons.meeting_room_outlined,
                  label: 'Locker',
                  value: locker,
                ),
              ),
              Expanded(
                child: _DetailItem(
                  icon: Icons.fingerprint_rounded,
                  label: 'Fingerprint',
                  value: fingerprint,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 16,
                color: _teal,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  keterangan,
                  style: const TextStyle(
                    color: _secondaryText,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            'ID Santri: $idSantri',
            style: const TextStyle(
              color: _secondaryText,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  static String _namaBulan(int bulan) {
    const bulanList = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return bulanList[bulan - 1];
  }
}

class _DetailItem extends StatelessWidget {
  const _DetailItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 17, color: const Color(0xFF00897B)),
        const SizedBox(width: 7),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Color(0xFF6B7280),
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: const TextStyle(
                  color: Color(0xFF172033),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE7ECF3)),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.history_rounded,
            size: 46,
            color: Color(0xFF94A3B8),
          ),
          SizedBox(height: 14),
          Text(
            'Belum Ada Aktivitas',
            style: TextStyle(
              color: Color(0xFF172033),
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 7),
          Text(
            'Riwayat akses akan muncul otomatis setelah ada aktivitas fingerprint.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF6B7280),
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
