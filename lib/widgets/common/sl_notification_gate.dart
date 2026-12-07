import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide LockState;

import '../../core/theme/sl_palette.dart';
import '../../services/notification_health.dart';
import '../../services/notification_service.dart';

/// VAPID public key Web (sama dengan yang dipakai WebLayout).
const String kWebVapidKey =
    'BK20WcgvslOWcyrDr_5CLoDVRZPyahSWlYGgNQBGr4tmDD-7a97-SdXSEjEILxRdHVgMGG2lj3r3RJo7SOqPfZQ';

/// Meminta izin notifikasi tepat setelah login, saat aplikasi pertama dibuka.
///
/// - Mobile (Android): memakai dialog izin bawaan sistem ("Izinkan ... mengirim
///   notifikasi kepada Anda?" dengan tombol Izinkan / Jangan izinkan) yang
///   muncul sebagai bottom sheet di atas aplikasi.
/// - Web: memakai pop up izin bawaan browser di bagian atas (Allow / Block).
///   Jika browser menolak menampilkannya tanpa interaksi pengguna (mis.
///   Firefox/Safari), muncul kartu kecil di atas dengan tombol "Izinkan"
///   sebagai gestur yang dibutuhkan browser.
///
/// Sudah diizinkan: token didaftarkan diam-diam. Sudah diblokir: tidak
/// diganggu lagi (sistem tidak akan menampilkan dialog ulang). Pendaftaran
/// memakai NotificationService.enableAndRegisterDevice yang sudah ada.
class SLNotificationGate extends StatefulWidget {
  final Widget child;
  final String? vapidKey;
  const SLNotificationGate({super.key, required this.child, this.vapidKey});

  @override
  State<SLNotificationGate> createState() => _SLNotificationGateState();
}

class _SLNotificationGateState extends State<SLNotificationGate> {
  /// Hanya tanya sekali per pembukaan aplikasi.
  static bool _askedThisLaunch = false;

  bool _showWebFallback = false;
  bool _busy = false;

  String? get _vapid => widget.vapidKey ?? (kIsWeb ? kWebVapidKey : null);

  @override
  void initState() {
    super.initState();
    // Tunggu aplikasi tergambar dulu supaya dialog muncul di atasnya.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 400), _init);
    });
  }

  Future<void> _init() async {
    if (!mounted) return;
    try {
      final perm = await NotificationHealth.permission();
      switch (perm) {
        case NotifPermission.granted:
          unawaited(
              NotificationService.enableAndRegisterDevice(vapidKey: _vapid));
          return;
        case NotifPermission.denied:
          return;
        case NotifPermission.notAsked:
          if (_askedThisLaunch) return;
          _askedThisLaunch = true;
          await _request();
      }
    } catch (_) {
      // Perangkat/browser tidak mendukung FCM: jangan menghalangi aplikasi.
    }
  }

  Future<void> _request() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      // Edge/Chrome bisa memakai prompt senyap (ikon di address bar) sehingga
      // permintaan menggantung; jangan biarkan tombol terkunci selamanya.
      await NotificationService.enableAndRegisterDevice(vapidKey: _vapid)
          .timeout(const Duration(seconds: 8), onTimeout: () => null);
    } catch (_) {}
    NotifPermission perm = NotifPermission.notAsked;
    try {
      perm = await NotificationHealth.permission();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _busy = false;
      // Browser mengabaikan permintaan tanpa gestur pengguna.
      _showWebFallback = kIsWeb && perm == NotifPermission.notAsked;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (_showWebFallback)
          Positioned(
          top: 16,
          left: 0,
          right: 0,
          child: SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x33000000),
                            blurRadius: 24,
                            offset: Offset(0, 8)),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.notifications_active_outlined,
                                color: p.accent),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Izinkan Smart Locker mengirim notifikasi?',
                                style: p.body.copyWith(
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: _busy
                                  ? null
                                  : () =>
                                      setState(() => _showWebFallback = false),
                              child: const Text('Nanti saja'),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              onPressed: _busy
                                  ? null
                                  : () async {
                                      await _request();
                                    },
                              child: const Text('Izinkan'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
