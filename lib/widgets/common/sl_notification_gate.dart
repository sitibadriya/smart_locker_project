import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide LockState;

import '../../core/theme/sl_palette.dart';
import '../../services/notification_health.dart';
import '../../services/notification_service.dart';
import 'sl_background.dart';
import 'sl_kit.dart';

/// VAPID public key Web (sama dengan yang dipakai WebLayout).
const String kWebVapidKey =
    'BK20WcgvslOWcyrDr_5CLoDVRZPyahSWlYGgNQBGr4tmDD-7a97-SdXSEjEILxRdHVgMGG2lj3r3RJo7SOqPfZQ';

/// Layar izin notifikasi SEBELUM aplikasi dibuka (web dan mobile).
///
/// - Sudah diizinkan: langsung masuk dan token didaftarkan diam-diam.
/// - Belum ditanya / diblokir: tampilkan penjelasan + tombol. Tombol ini
///   memberi "gestur pengguna" yang dibutuhkan browser agar dialog izin muncul.
/// - "Nanti saja" hanya berlaku sampai aplikasi ditutup; layar ini muncul lagi
///   pada pembukaan berikutnya selama izin belum diberikan.
/// Fungsi pendaftaran memakai NotificationService.enableAndRegisterDevice yang
/// sudah ada; tidak ada logika Firestore/FCM baru di sini.
class SLNotificationGate extends StatefulWidget {
  final Widget child;
  final String? vapidKey;
  const SLNotificationGate({super.key, required this.child, this.vapidKey});

  @override
  State<SLNotificationGate> createState() => _SLNotificationGateState();
}

enum _Phase { checking, ask, denied, done }

class _SLNotificationGateState extends State<SLNotificationGate> {
  static bool _skippedThisLaunch = false;

  _Phase _phase = _Phase.checking;
  bool _busy = false;

  String? get _vapid => widget.vapidKey ?? (kIsWeb ? kWebVapidKey : null);

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    if (_skippedThisLaunch) {
      _set(_Phase.done);
      return;
    }
    try {
      final perm = await NotificationHealth.permission();
      switch (perm) {
        case NotifPermission.granted:
          unawaited(NotificationService.enableAndRegisterDevice(
              vapidKey: _vapid));
          _set(_Phase.done);
          break;
        case NotifPermission.denied:
          _set(_Phase.denied);
          break;
        case NotifPermission.notAsked:
          _set(_Phase.ask);
          break;
      }
    } catch (_) {
      // Browser/perangkat tidak mendukung FCM: jangan menghalangi aplikasi.
      _set(_Phase.done);
    }
  }

  void _set(_Phase p) {
    if (mounted) setState(() => _phase = p);
  }

  void _skip() {
    _skippedThisLaunch = true;
    _set(_Phase.done);
  }

  Future<void> _enable() async {
    if (_busy) return;
    setState(() => _busy = true);
    String? token;
    try {
      token = await NotificationService.enableAndRegisterDevice(
          vapidKey: _vapid);
    } catch (_) {}
    NotifPermission perm = NotifPermission.notAsked;
    try {
      perm = await NotificationHealth.permission();
    } catch (_) {}
    if (!mounted) return;
    setState(() => _busy = false);

    if (perm == NotifPermission.granted) {
      if (token == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Izin diberikan, tetapi perangkat belum terdaftar. '
              'Periksa di halaman Notifikasi.'),
        ));
      }
      _set(_Phase.done);
    } else if (perm == NotifPermission.denied) {
      _set(_Phase.denied);
    }
  }

  Future<void> _recheck() async {
    setState(() => _busy = true);
    NotifPermission perm = NotifPermission.denied;
    try {
      perm = await NotificationHealth.permission();
    } catch (_) {}
    if (!mounted) return;
    setState(() => _busy = false);
    if (perm == NotifPermission.granted) {
      unawaited(
          NotificationService.enableAndRegisterDevice(vapidKey: _vapid));
      _set(_Phase.done);
    } else if (perm == NotifPermission.notAsked) {
      _set(_Phase.ask);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_phase == _Phase.done) return widget.child;
    if (_phase == _Phase.checking) {
      return const SLBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    final p = context.sl;
    final denied = _phase == _Phase.denied;
    final howTo = kIsWeb
        ? 'Klik ikon gembok di sebelah alamat situs, ubah "Notifikasi" '
            'menjadi "Izinkan", lalu tekan tombol di bawah.'
        : 'Buka Pengaturan perangkat > Aplikasi > Smart Locker > Notifikasi, '
            'izinkan, lalu kembali ke sini.';

    Widget point(IconData icon, String text) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              Icon(icon, size: 20, color: p.accent),
              const SizedBox(width: 12),
              Expanded(child: Text(text, style: p.body)),
            ],
          ),
        );

    return SLBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: SLGlass(
                  padding: const EdgeInsets.all(26),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: SLIconCircle(
                          denied
                              ? Icons.notifications_off_outlined
                              : Icons.notifications_active_outlined,
                          color: denied ? p.warn : p.accent,
                          size: 76,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        denied ? 'Notifikasi diblokir' : 'Aktifkan notifikasi',
                        textAlign: TextAlign.center,
                        style: p.h1,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        denied
                            ? 'Tanpa izin, peringatan keamanan locker tidak '
                                'akan sampai ke perangkat ini. $howTo'
                            : 'Peringatan penting dikirim langsung ke '
                                'perangkat ini, juga saat aplikasi ditutup.',
                        textAlign: TextAlign.center,
                        style: p.body,
                      ),
                      if (!denied) ...[
                        const SizedBox(height: 20),
                        point(Icons.gpp_maybe_outlined,
                            'Pintu dibuka paksa atau kondisi bahaya'),
                        point(Icons.warning_amber_rounded,
                            'Peringatan keamanan dari perangkat locker'),
                        point(Icons.fingerprint_rounded,
                            'Percobaan akses gagal berulang'),
                      ],
                      const SizedBox(height: 14),
                      SLPrimaryButton(
                        label: denied
                            ? 'Saya sudah mengizinkan'
                            : 'Aktifkan notifikasi',
                        icon: denied
                            ? Icons.refresh_rounded
                            : Icons.notifications_active_rounded,
                        loading: _busy,
                        onPressed: denied ? _recheck : _enable,
                      ),
                      const SizedBox(height: 10),
                      SLGhostButton(
                        label: denied
                            ? 'Lanjutkan tanpa notifikasi'
                            : 'Nanti saja',
                        onPressed: _busy ? null : _skip,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
