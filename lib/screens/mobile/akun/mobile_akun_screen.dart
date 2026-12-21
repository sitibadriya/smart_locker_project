import 'package:flutter/material.dart' hide LockState;

import '../../../core/theme/sl_palette.dart';
import '../../../services/notification_service.dart';
import '../../../widgets/common/sl_dialogs.dart';
import '../../../widgets/common/sl_kit.dart';
import '../../../widgets/common/sl_theme_picker.dart';

/// Halaman Akun. Data pengguna dan fungsi keluar dikirim dari luar.
class MobileAkunScreen extends StatelessWidget {
  final String userName;
  final String? userEmail;
  final String roleLabel;
  final VoidCallback? onNotifikasi;
  final VoidCallback? onFingerprint; // null = disembunyikan (Sarpras)
  final VoidCallback onSistem;
  final Future<void> Function()? onLogout;

  const MobileAkunScreen({
    super.key,
    required this.userName,
    this.userEmail,
    required this.roleLabel,
    this.onNotifikasi,
    this.onFingerprint,
    required this.onSistem,
    this.onLogout,
  });

  Future<void> _confirmLogout(BuildContext context) async {
    final yes = await showSLConfirm(
      context,
      title: 'Keluar dari akun?',
      message: 'Kamu perlu masuk lagi untuk memakai aplikasi.',
      confirmLabel: 'Keluar',
      danger: true,
      icon: Icons.logout_rounded,
    );
    if (yes && onLogout != null) await onLogout!();
  }

  void _openSettings(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      // Bisa memakai tinggi penuh dan isinya bisa digulir, supaya tidak
      // overflow saat HP mendatar atau font diperbesar.
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final p = ctx.sl;
        return Align(
          alignment: Alignment.bottomCenter,
          heightFactor: 1, // tinggi mengikuti isi, area di atas tetap bisa ditutup
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Container(
          decoration: BoxDecoration(
            color: p.surfaceSolid,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Pengaturan', style: p.h2),
                  const SizedBox(height: 16),
                  SLGlass(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        const SLIconCircle(Icons.notifications_active_outlined,
                            size: 42),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Notifikasi perangkat', style: p.title),
                              Text('Terima peringatan akses ditolak',
                                  style: p.caption),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () async {
                            final token = await NotificationService
                                .enableAndRegisterDevice();
                            if (!ctx.mounted) return;
                            ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                              content: Text(token == null
                                  ? 'Notifikasi belum aktif. Periksa izin aplikasi.'
                                  : 'Notifikasi perangkat aktif.'),
                            ));
                          },
                          child: const Text('Aktifkan'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const SLGlass(
                    padding: EdgeInsets.all(16),
                    child: SizedBox(width: double.infinity, child: SLThemePicker()),
                  ),
                ],
              ),
            ),
          ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    final initial =
        userName.trim().isEmpty ? '?' : userName.trim()[0].toUpperCase();

    Widget row(IconData icon, String label, VoidCallback onTap) {
      return SLGlass(
        margin: const EdgeInsets.only(bottom: 10),
        radius: 20,
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: p.accent, size: 22),
            const SizedBox(width: 14),
            Expanded(child: Text(label, style: p.title)),
            Icon(Icons.chevron_right_rounded, color: p.textDim),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        const SLHeader(title: 'Akun', showThemeToggle: true),
        const SizedBox(height: 16),
        SLGlass(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                alignment: Alignment.center,
                decoration:
                    BoxDecoration(shape: BoxShape.circle, gradient: p.gradient),
                child: Text(initial,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(userName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: p.title.copyWith(fontSize: 17)),
                    const SizedBox(height: 2),
                    Text(roleLabel, style: p.caption),
                    if (userEmail != null && userEmail!.isNotEmpty)
                      Text(userEmail!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: p.caption),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (onNotifikasi != null)
          row(Icons.notifications_none_rounded, 'Notifikasi', onNotifikasi!),
        if (onFingerprint != null)
          row(Icons.fingerprint_rounded, 'Fingerprint', onFingerprint!),
        row(Icons.check_circle_outline_rounded, 'Status sistem', onSistem),
        row(Icons.settings_outlined, 'Pengaturan', () => _openSettings(context)),
        if (onLogout != null) ...[
          const SizedBox(height: 14),
          SLGhostButton(
            label: 'Keluar',
            icon: Icons.logout_rounded,
            color: p.danger,
            onPressed: () => _confirmLogout(context),
          ),
        ],
      ],
    );
  }
}
