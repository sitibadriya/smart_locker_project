import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/theme/sl_palette.dart';
import '../../services/notification_history_service.dart';

/// Menampilkan banner dalam aplikasi setiap ada notifikasi BARU di koleksi
/// `notifications` (ditulis notifier untuk semua jenis: BAHAYA, WASPADA,
/// RECOVERY, INFO). Ini membuat notifikasi tetap terlihat saat aplikasi
/// terbuka, termasuk di Web (pesan data-only tidak ditampilkan browser saat
/// tab aktif) dan walau push FCM terlambat. Hanya membaca Firestore.
class SLNotificationHost extends StatefulWidget {
  final Widget child;
  const SLNotificationHost({super.key, required this.child});

  @override
  State<SLNotificationHost> createState() => _SLNotificationHostState();
}

class _SLNotificationHostState extends State<SLNotificationHost> {
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  final Set<String> _seen = {};
  bool _primed = false;

  @override
  void initState() {
    super.initState();
    _sub = NotificationHistoryService.watchLatest(limit: 20).listen(
      _onSnapshot,
      onError: (_) {}, // mis. belum login / tidak punya hak baca
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _onSnapshot(QuerySnapshot<Map<String, dynamic>> snap) {
    if (!_primed) {
      _seen.addAll(snap.docs.map((d) => d.id));
      _primed = true;
      return;
    }
    for (final c in snap.docChanges) {
      if (c.type != DocumentChangeType.added) continue;
      final doc = c.doc;
      if (!_seen.add(doc.id)) continue;
      final data = doc.data();
      if (data == null || data['read'] == true) continue;
      // Hanya kejadian baru: abaikan dokumen lama yang baru muncul dari cache.
      final created = data['createdAt'];
      if (created is Timestamp &&
          DateTime.now().difference(created.toDate()) >
              const Duration(minutes: 2)) {
        continue;
      }
      _show(data);
    }
  }

  void _show(Map<String, dynamic> data) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final p = context.sl;

    final level = (data['level'] ?? '').toString().toLowerCase();
    final category = (data['category'] ?? '').toString().toUpperCase();
    final danger = level == 'danger';
    final Color c = danger
        ? p.danger
        : (level == 'warning'
            ? p.warn
            : (category == 'RECOVERY' ? p.ok : p.accent));
    final IconData icon = danger
        ? Icons.gpp_maybe_rounded
        : (level == 'warning'
            ? Icons.warning_amber_rounded
            : (category == 'RECOVERY'
                ? Icons.check_circle_outline_rounded
                : Icons.info_outline_rounded));

    final title = (data['title'] ?? 'Smart Locker').toString();
    final body = (data['body'] ?? '').toString();
    final narrow = MediaQuery.of(context).size.width < 600;

    if (danger) messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.surfaceSolid,
        duration: Duration(seconds: danger ? 10 : 6),
        margin: EdgeInsets.fromLTRB(16, 0, 16, narrow ? 96 : 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: c.withAlpha(140)),
        ),
        content: Row(
          children: [
            Icon(icon, color: c, size: 26),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: p.text,
                          fontWeight: FontWeight.w800,
                          fontSize: 14)),
                  if (body.isNotEmpty)
                    Text(body,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.textDim, fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
        action: SnackBarAction(
          label: 'Tutup',
          textColor: c,
          onPressed: () {},
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
