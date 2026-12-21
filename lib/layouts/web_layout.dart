import 'package:flutter/material.dart';

import '../core/theme/sl_palette.dart';
import '../core/theme/theme_controller.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../screens/web/dashboard/web_dashboard_screen.dart';
import '../screens/web/fingerprint/web_fingerprint_screen.dart';
import '../screens/web/locker/web_locker_screen.dart';
import '../screens/web/notifikasi/web_notifikasi_screen.dart';
import '../screens/web/pengaturan/web_pengaturan_screen.dart';
import '../screens/web/riwayat/web_riwayat_screen.dart';
import '../screens/web/santri/web_santri_screen.dart';
import '../screens/web/system/web_system_screen.dart';
import '../widgets/common/sl_background.dart';
import '../widgets/common/sl_dialogs.dart';

class _Nav {
  final String title;
  final IconData icon;
  final Widget page;
  const _Nav(this.title, this.icon, this.page);
}

class WebLayout extends StatefulWidget {
  final AppUserProfile profile;

  const WebLayout({super.key, required this.profile});

  @override
  State<WebLayout> createState() => _WebLayoutState();
}

class _WebLayoutState extends State<WebLayout> {
  int selectedIndex = 0;
  bool _registeringNotifications = false;

  static const String _vapidKey =
      'BK20WcgvslOWcyrDr_5CLoDVRZPyahSWlYGgNQBGr4tmDD-7a97-SdXSEjEILxRdHVgMGG2lj3r3RJo7SOqPfZQ';

  bool get _isSarpras => widget.profile.role == AppRole.sarpras;

  late final List<_Nav> _dasar = _isSarpras
      ? const [
          _Nav('Monitoring Locker', Icons.meeting_room_outlined,
              WebLockerScreen(isSarpras: true)),
          _Nav('Riwayat Akses', Icons.history_rounded, WebRiwayatScreen()),
          _Nav('Notifikasi', Icons.notifications_none_rounded,
              WebNotifikasiScreen()),
          _Nav('Status Sistem', Icons.check_circle_outline_rounded,
              WebSystemScreen()),
        ]
      : const [
          _Nav('Dashboard', Icons.home_outlined, WebDashboardScreen()),
          _Nav('Data Santri', Icons.groups_outlined, WebSantriScreen()),
          _Nav('Manajemen Locker', Icons.meeting_room_outlined,
              WebLockerScreen()),
          _Nav(
              'Fingerprint', Icons.fingerprint_rounded, WebFingerprintScreen()),
          _Nav('Riwayat Akses', Icons.history_rounded, WebRiwayatScreen()),
          _Nav('Notifikasi', Icons.notifications_none_rounded,
              WebNotifikasiScreen()),
          _Nav('Status Sistem', Icons.check_circle_outline_rounded,
              WebSystemScreen()),
        ];

  late final List<_Nav> _items = [
    ..._dasar,
    _Nav('Pengaturan', Icons.tune_rounded,
        WebPengaturanScreen(profile: widget.profile)),
  ];

  // Fungsi lama: daftarkan token FCM Web (tidak diubah).
  Future<void> _enableNotifications() async {
    setState(() => _registeringNotifications = true);
    final token = await NotificationService.enableAndRegisterDevice(
      vapidKey: _vapidKey,
    );
    if (!mounted) return;
    setState(() => _registeringNotifications = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(token == null
            ? 'Notifikasi belum diaktifkan. Periksa izin browser dan konfigurasi FCM Web.'
            : 'Notifikasi Web berhasil diaktifkan.'),
      ),
    );
  }

  Future<void> _logout() async {
    final yes = await showSLConfirm(
      context,
      title: 'Keluar dari akun?',
      message: 'Kamu perlu masuk lagi untuk memakai aplikasi.',
      confirmLabel: 'Keluar',
      danger: true,
      icon: Icons.logout_rounded,
    );
    if (yes) await AuthService.signOut();
  }

  Widget _sidebar(BuildContext context,
      {required bool inDrawer, double width = 252}) {
    final p = context.sl;
    return Container(
      width: width,
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(right: BorderSide(color: p.border)),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
              child: Row(
                children: [
                  Icon(Icons.lock_outline_rounded, color: p.accent, size: 24),
                  const SizedBox(width: 10),
                  Text('Smart Locker', style: p.title.copyWith(fontSize: 18)),
                ],
              ),
            ),
            // Daftar menu bisa digulir agar tidak overflow di layar pendek
            // (HP posisi mendatar, laptop kecil).
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  for (var i = 0; i < _items.length; i++)
                    _NavTile(
                      item: _items[i],
                      selected: i == selectedIndex,
                      onTap: () {
                        setState(() => selectedIndex = i);
                        if (inDrawer) Navigator.pop(context);
                      },
                    ),
                ],
              ),
            ),
            if (inDrawer)
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 8, 22, 0),
                child: Text(
                  widget.profile.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: p.body.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 4),
              child: Text(widget.profile.roleLabel, style: p.caption),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
              child: ListTile(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                leading: Icon(Icons.logout_rounded, color: p.danger),
                title: Text('Keluar',
                    style: p.body.copyWith(
                        color: p.danger, fontWeight: FontWeight.w800)),
                onTap: _logout,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    final safeIndex = selectedIndex.clamp(0, _items.length - 1).toInt();

    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 900;
      final narrow = c.maxWidth < 600;
      final sideW = c.maxWidth >= 1100 ? 252.0 : 220.0;
      return Scaffold(
        backgroundColor: p.bgBottom,
        drawer: wide
            ? null
            : Drawer(
                backgroundColor: p.surfaceSolid,
                child: _sidebar(context, inDrawer: true),
              ),
        body: SLBackground(
          child: Row(
            children: [
              if (wide) _sidebar(context, inDrawer: false, width: sideW),
              Expanded(
                child: Column(
                  children: [
                    Container(
                      height: narrow ? 64 : 76,
                      padding:
                          EdgeInsets.symmetric(horizontal: narrow ? 8 : 24),
                      child: Row(
                        children: [
                          if (!wide)
                            Builder(
                              builder: (ctx) => IconButton(
                                tooltip: 'Menu',
                                onPressed: () => Scaffold.of(ctx).openDrawer(),
                                icon: Icon(Icons.menu_rounded, color: p.text),
                              ),
                            ),
                          Expanded(
                            child: Text(
                              _items[safeIndex].title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  narrow ? p.h1.copyWith(fontSize: 20) : p.h1,
                            ),
                          ),
                          // Kelompok kanan: tema, lonceng, nama akun.
                          // Title di atas memakai Expanded, jadi kelompok ini
                          // selalu menempel di ujung kanan header.
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Padding(
                                padding: EdgeInsets.symmetric(
                                    horizontal: narrow ? 0 : 12),
                                child: const ThemeModeButton(compact: true),
                              ),
                              IconButton(
                                tooltip: 'Aktifkan notifikasi browser',
                                onPressed: _registeringNotifications
                                    ? null
                                    : _enableNotifications,
                                icon: _registeringNotifications
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2),
                                      )
                                    : Icon(Icons.notifications_none_rounded,
                                        color: p.text),
                              ),
                              // Nama pengguna disembunyikan di HP (ada di menu).
                              if (!narrow) ...[
                                const SizedBox(width: 8),
                                ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 240),
                                  child: Text(
                                    widget.profile.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: p.body
                                        .copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Material(
                        type: MaterialType.transparency,
                        child: IndexedStack(
                          index: safeIndex,
                          children: [for (final it in _items) it.page],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _NavTile extends StatelessWidget {
  final _Nav item;
  final bool selected;
  final VoidCallback onTap;
  const _NavTile(
      {required this.item, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: Container(
        decoration: BoxDecoration(
          gradient: selected ? p.gradient : null,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Icon(item.icon,
                      size: 20, color: selected ? Colors.white : p.textDim),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      item.title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight:
                            selected ? FontWeight.w800 : FontWeight.w600,
                        color: selected ? Colors.white : p.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
