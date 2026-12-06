import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide LockState;

import '../../core/theme/sl_palette.dart';
import '../../services/notification_health.dart';
import '../../services/notification_history_service.dart';
import '../../services/notification_service.dart';
import 'sl_kit.dart';
import 'sl_notification_gate.dart';

enum _Filter { semua, penting, ditolak }

class _Item {
  final String id;
  final String title;
  final String body;
  final DateTime? time;
  final String level; // danger | warning | ok | info
  final bool unread;
  final bool denied;
  const _Item({
    required this.id,
    required this.title,
    required this.body,
    required this.time,
    required this.level,
    this.unread = false,
    this.denied = false,
  });
}

/// Pusat notifikasi (web dan mobile): kartu status koneksi notifikasi +
/// daftar SEMUA jenis kejadian.
///
/// Sumber (hanya dibaca, tidak ada koneksi/penulisan baru selain tanda dibaca
/// yang sudah ada di NotificationHistoryService):
/// - `notifications` : riwayat yang ditulis notifier (BAHAYA, WASPADA,
///   RECOVERY, INFO).
/// - `locker-activity`: akses DITOLAK, BAHAYA, PERINGATAN langsung dari
///   perangkat, sehingga tetap tampil walau notifier belum berjalan.
/// Item dengan id sama (event yang sama) hanya ditampilkan sekali.
class SLNotificationCenter extends StatefulWidget {
  final String? vapidKey;
  const SLNotificationCenter({super.key, this.vapidKey});

  @override
  State<SLNotificationCenter> createState() => _SLNotificationCenterState();
}

class _SLNotificationCenterState extends State<SLNotificationCenter> {
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _history =
      NotificationHistoryService.watchLatest(limit: 60);
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _activity =
      FirebaseFirestore.instance
          .collection('locker-activity')
          .orderBy('waktu', descending: true)
          .limit(60)
          .snapshots();

  late Future<NotifHealth> _health = _loadHealth();
  _Filter _filter = _Filter.semua;
  bool _enabling = false;

  String? get _vapid => widget.vapidKey ?? (kIsWeb ? kWebVapidKey : null);

  Future<NotifHealth> _loadHealth() =>
      NotificationHealth.check(vapidKey: _vapid);

  Future<void> _enable() async {
    setState(() => _enabling = true);
    try {
      await NotificationService.enableAndRegisterDevice(vapidKey: _vapid);
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _enabling = false;
      _health = _loadHealth();
    });
  }

  static DateTime? _time(dynamic v) {
    if (v is Timestamp) return v.toDate();
    if (v is String) return DateTime.tryParse(v)?.toLocal();
    return null;
  }

  List<_Item> _merge(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> history,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> activity,
  ) {
    final items = <_Item>[];
    final ids = <String>{};

    for (final d in history) {
      final m = d.data();
      ids.add(d.id);
      final cat = (m['category'] ?? '').toString().toUpperCase();
      final lv = (m['level'] ?? '').toString().toLowerCase();
      final level = cat == 'RECOVERY'
          ? 'ok'
          : (lv == 'danger' ? 'danger' : (lv == 'warning' ? 'warning' : 'info'));
      items.add(_Item(
        id: d.id,
        title: (m['title'] ?? 'Smart Locker').toString(),
        body: (m['body'] ?? '').toString(),
        time: _time(m['createdAt']) ?? _time(m['occurred_at']),
        level: level,
        unread: m['read'] != true,
      ));
    }

    for (final d in activity) {
      if (ids.contains(d.id)) continue;
      final m = d.data();
      final hasil = (m['hasilAkses'] ?? '').toString().toUpperCase();
      if (hasil != 'DITOLAK' && hasil != 'BAHAYA' && hasil != 'PERINGATAN') {
        continue;
      }
      final locker = (m['idLocker'] ?? '-').toString();
      final nama = (m['namaSantri'] ?? '').toString().trim();
      final ket = (m['keterangan'] ?? '').toString().trim();
      final detail = [
        if (nama.isNotEmpty && nama != '-') nama,
        if (ket.isNotEmpty && ket != '-') ket,
      ].join(' · ');
      items.add(_Item(
        id: d.id,
        title: hasil == 'DITOLAK'
            ? 'Akses ditolak · Locker $locker'
            : (hasil == 'BAHAYA'
                ? 'Bahaya · Locker $locker'
                : 'Peringatan · Locker $locker'),
        body: detail,
        time: _time(m['waktu']),
        level: hasil == 'BAHAYA'
            ? 'danger'
            : (hasil == 'PERINGATAN' ? 'warning' : 'warning'),
        denied: hasil == 'DITOLAK',
      ));
    }

    items.sort((a, b) {
      final ta = a.time ?? DateTime.fromMillisecondsSinceEpoch(0);
      final tb = b.time ?? DateTime.fromMillisecondsSinceEpoch(0);
      return tb.compareTo(ta);
    });
    return items.take(80).toList();
  }

  bool _match(_Item i) {
    switch (_filter) {
      case _Filter.semua:
        return true;
      case _Filter.penting:
        return i.level == 'danger' || i.level == 'warning';
      case _Filter.ditolak:
        return i.denied;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _history,
      builder: (context, hSnap) {
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _activity,
          builder: (context, aSnap) {
            final hDocs = hSnap.data?.docs ?? const [];
            final aDocs = aSnap.data?.docs ?? const [];
            final loading = !hSnap.hasData &&
                !aSnap.hasData &&
                !hSnap.hasError &&
                !aSnap.hasError;
            final items = _merge(hDocs, aDocs).where(_match).toList();
            final unread =
                hDocs.where((d) => d.data()['read'] != true).toList();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _statusCard(p),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 40,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            SLChip(
                              label: 'Semua',
                              selected: _filter == _Filter.semua,
                              onTap: () =>
                                  setState(() => _filter = _Filter.semua),
                            ),
                            const SizedBox(width: 10),
                            SLChip(
                              label: 'Penting',
                              selected: _filter == _Filter.penting,
                              onTap: () =>
                                  setState(() => _filter = _Filter.penting),
                            ),
                            const SizedBox(width: 10),
                            SLChip(
                              label: 'Akses ditolak',
                              selected: _filter == _Filter.ditolak,
                              onTap: () =>
                                  setState(() => _filter = _Filter.ditolak),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (unread.isNotEmpty)
                      TextButton(
                        onPressed: () async {
                          try {
                            await NotificationHistoryService.markAllAsRead(
                                hDocs);
                          } catch (_) {}
                        },
                        child: Text('Tandai dibaca (${unread.length})'),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (loading)
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(
                        child: CircularProgressIndicator(color: p.accent)),
                  )
                else if (items.isEmpty)
                  SLEmpty(
                    icon: Icons.notifications_none_rounded,
                    title: 'Belum ada notifikasi',
                    subtitle: hSnap.hasError && aSnap.hasError
                        ? 'Riwayat tidak dapat dimuat. Periksa koneksi.'
                        : 'Peringatan locker akan muncul di sini.',
                  )
                else
                  for (final i in items) _tile(p, i),
              ],
            );
          },
        );
      },
    );
  }

  Widget _statusCard(SLPalette p) {
    return FutureBuilder<NotifHealth>(
      future: _health,
      builder: (context, snap) {
        Color color = p.textDim;
        IconData icon = Icons.sync_rounded;
        String title = 'Memeriksa notifikasi…';
        String desc = 'Mengecek izin dan pendaftaran perangkat.';
        bool needAction = false;
        String actionLabel = 'Aktifkan';

        final h = snap.data;
        if (h != null) {
          if (h.permission == NotifPermission.denied) {
            color = p.danger;
            icon = Icons.notifications_off_outlined;
            title = 'Izin notifikasi diblokir';
            desc = kIsWeb
                ? 'Izinkan notifikasi lewat ikon gembok di address bar, lalu periksa ulang.'
                : 'Izinkan notifikasi di Pengaturan perangkat, lalu periksa ulang.';
            actionLabel = 'Periksa ulang';
            needAction = true;
          } else if (h.permission == NotifPermission.notAsked) {
            color = p.warn;
            icon = Icons.notifications_none_rounded;
            title = 'Notifikasi belum diaktifkan';
            desc = 'Aktifkan agar peringatan sampai ke perangkat ini.';
            needAction = true;
          } else if (h.deviceRegistered == true) {
            color = p.ok;
            icon = Icons.notifications_active_rounded;
            title = 'Notifikasi aktif';
            desc = 'Izin diberikan dan perangkat ini terdaftar di server. '
                'Pengiriman bergantung pada program notifier yang berjalan.';
          } else {
            color = p.warn;
            icon = Icons.cloud_off_rounded;
            title = 'Perangkat belum terdaftar';
            desc = h.error == null
                ? 'Izin sudah ada, tetapi token belum tercatat di server.'
                : 'Pendaftaran gagal. Periksa koneksi lalu coba lagi.';
            needAction = true;
          }
        }

        return SLGlass(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  SLIconCircle(icon, color: color, size: 48),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: p.title.copyWith(color: color)),
                        const SizedBox(height: 2),
                        Text(desc, style: p.caption),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  if (needAction)
                    Expanded(
                      child: SLPrimaryButton(
                        label: actionLabel,
                        height: 46,
                        loading: _enabling,
                        onPressed: h?.permission == NotifPermission.denied
                            ? () => setState(() => _health = _loadHealth())
                            : _enable,
                      ),
                    ),
                  if (needAction) const SizedBox(width: 10),
                  Expanded(
                    child: SLGhostButton(
                      label: 'Periksa ulang',
                      height: 46,
                      onPressed: () =>
                          setState(() => _health = _loadHealth()),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _tile(SLPalette p, _Item i) {
    final Color c;
    final IconData icon;
    switch (i.level) {
      case 'danger':
        c = p.danger;
        icon = Icons.gpp_maybe_rounded;
        break;
      case 'warning':
        c = p.warn;
        icon = i.denied ? Icons.block_rounded : Icons.warning_amber_rounded;
        break;
      case 'ok':
        c = p.ok;
        icon = Icons.check_circle_outline_rounded;
        break;
      default:
        c = p.accent;
        icon = Icons.info_outline_rounded;
    }
    final t = i.time;
    return SLGlass(
      margin: const EdgeInsets.only(bottom: 10),
      radius: 22,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SLIconCircle(icon, color: c, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(i.title,
                          style: p.title.copyWith(fontSize: 15)),
                    ),
                    if (i.unread)
                      Container(
                        width: 9,
                        height: 9,
                        margin: const EdgeInsets.only(left: 8),
                        decoration:
                            BoxDecoration(color: c, shape: BoxShape.circle),
                      ),
                  ],
                ),
                if (t != null) ...[
                  const SizedBox(height: 2),
                  Text(slDateTime(t), style: p.caption),
                ],
                if (i.body.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(i.body, style: p.body.copyWith(fontSize: 13)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
