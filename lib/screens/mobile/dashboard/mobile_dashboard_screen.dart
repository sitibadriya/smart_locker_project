import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide LockState;

import '../../../core/theme/sl_palette.dart';
import '../../../models/santri.dart';
import '../../../repositories/fingerprint_repository.dart';
import '../../../widgets/common/sl_actions.dart';
import '../../../widgets/common/sl_device_health.dart';
import '../../../widgets/common/sl_kit.dart';
import 'mobile_beranda_view.dart';

/// Beranda mobile. Sumber data TIDAK berubah:
/// `locker-config` (idLocker, statusPintu = TERBUKA/TERTUTUP), `santri`,
/// `fingerprint-mapping`, `locker-activity` (hanya dibaca untuk hitungan).
class MobileDashboardScreen extends StatefulWidget {
  final VoidCallback? onLockerTap;
  final VoidCallback? onFingerprint; // null = tile Fingerprint hanya info
  final VoidCallback? onHistory;
  final VoidCallback? onBell;
  final int unreadCount;

  /// Fungsi remote-unlock lama (null = mode pantau / Sarpras).
  final Future<void> Function(String idLocker)? onUnlock;
  final bool? Function(Map<String, dynamic> data)? isOnline;
  final String? Function(Map<String, dynamic> data)? ownerOf;

  const MobileDashboardScreen({
    super.key,
    this.onLockerTap,
    this.onFingerprint,
    this.onHistory,
    this.onBell,
    this.unreadCount = 0,
    this.onUnlock,
    this.isOnline,
    this.ownerOf,
  });

  @override
  State<MobileDashboardScreen> createState() => _MobileDashboardScreenState();
}

class _MobileDashboardScreenState extends State<MobileDashboardScreen> {
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _stream =
      FirebaseFirestore.instance
          .collection('locker-config')
          .snapshots(includeMetadataChanges: true); // agar isFromCache terbaca
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _santriStream =
      FirebaseFirestore.instance.collection('santri').snapshots();
  late final Stream<List<Map<String, dynamic>>> _fpStream =
      FingerprintRepository().watchAllFingerprintMapping();

  int _selected = 0;

  // Hitungan riwayat per locker (dihitung di server).
  String? _countsFor;
  int _countsUnread = -1;
  int? _allowed;
  int? _denied;

  Future<void> _loadCounts(String id) async {
    _countsFor = id;
    _countsUnread = widget.unreadCount;
    try {
      final col = FirebaseFirestore.instance.collection('locker-activity');
      final a = await col
          .where('idLocker', isEqualTo: id)
          .where('hasilAkses', isEqualTo: 'DIIZINKAN')
          .count()
          .get();
      final d = await col
          .where('idLocker', isEqualTo: id)
          .where('hasilAkses', isEqualTo: 'DITOLAK')
          .count()
          .get();
      if (!mounted || _countsFor != id) return;
      setState(() {
        _allowed = a.count ?? 0;
        _denied = d.count ?? 0;
      });
    } catch (_) {
      // Gagal menghitung: tampil '-'.
    }
  }

  // Dibangun ulang tiap 15 detik agar umur data (lastSeen) ikut berjalan.
  @override
  Widget build(BuildContext context) => SLTicker(builder: _buildBody);

  Widget _buildBody(BuildContext context) {
    final p = context.sl;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
              child: Text('Gagal memuat status locker', style: p.body));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator(color: p.accent));
        }

        final lockers = snapshot.data?.docs ?? [];
        if (lockers.isEmpty) {
          return const Center(
            child: SLEmpty(
              icon: Icons.inventory_2_outlined,
              title: 'Belum ada locker terdaftar',
            ),
          );
        }

        String idOf(QueryDocumentSnapshot<Map<String, dynamic>> d) =>
            (d.data()['idLocker'] ?? d.id).toString();

        final index = _selected.clamp(0, lockers.length - 1);
        final doc = lockers[index];
        final data = doc.data();
        final id = idOf(doc);

        // Kondisi perangkat & koneksi HP (murni dibaca dari data yang ada).
        final device = DeviceStatus.from(data);
        final phoneOffline = snapshot.data?.metadata.isFromCache ?? false;
        final block = device.blockFor(
          phoneOffline: phoneOffline,
          sending: doc.metadata.hasPendingWrites,
        );

        if (_countsFor != id || _countsUnread != widget.unreadCount) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _loadCounts(id);
          });
        }

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _santriStream,
          builder: (context, santriSnap) {
            String? owner;
            if (widget.ownerOf != null) {
              owner = widget.ownerOf!(data);
            } else {
              final activeId = (data['activeSantriId'] ?? '').toString();
              Santri? match;
              Santri? byLocker;
              for (final d in santriSnap.data?.docs ?? const []) {
                final sn = Santri.fromFirestore(d.data());
                if (activeId.isNotEmpty && sn.idSantri == activeId) {
                  match = sn;
                  break;
                }
                if (sn.lockerId == id &&
                    (byLocker == null ||
                        (sn.statusAktif && !byLocker.statusAktif))) {
                  byLocker = sn;
                }
              }
              match ??= byLocker;
              owner = (match == null || match.nama.isEmpty) ? null : match.nama;
            }

            return StreamBuilder<List<Map<String, dynamic>>>(
              stream: _fpStream,
              builder: (context, fpSnap) {
                final n = (fpSnap.data ?? const <Map<String, dynamic>>[])
                    .where((m) => (m['idLocker'] ?? '').toString() == id)
                    .length;

                return MobileBerandaView(
                  lockerLabels: lockers.map(idOf).toList(),
                  selectedIndex: index,
                  onSelectLocker: (i) => setState(() {
                    _selected = i;
                    _allowed = null;
                    _denied = null;
                  }),
                  state: device
                      .doorState(LockStateX.fromStatus(data['statusPintu'])),
                  online: widget.isOnline?.call(data),
                  device: device,
                  unlockBlock: block,
                  ownerName: owner,
                  canUnlock: widget.onUnlock != null,
                  onUnlock: () =>
                      SLActions.remoteUnlock(context, id, custom: widget.onUnlock),
                  fingerprintText: '$n / 5',
                  allowedCount: _allowed,
                  deniedCount: _denied,
                  onFingerprint: widget.onFingerprint,
                  onHistory: widget.onHistory ?? () {},
                  unreadCount: widget.unreadCount,
                  onBell: widget.onBell,
                  onCardTap: widget.onLockerTap,
                );
              },
            );
          },
        );
      },
    );
  }
}
