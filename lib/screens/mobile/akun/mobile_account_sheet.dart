import 'package:flutter/material.dart';

import '../../../core/theme/sl_palette.dart';
import '../../../services/notification_service.dart';
import '../../../widgets/sl/sl_dialogs.dart';
import '../../../widgets/sl/sl_kit.dart';
import '../../../widgets/sl/sl_theme_picker.dart';

/// Akun di mobile cukup satu lembar kecil: nama, notifikasi, tema, keluar.
Future<void> showMobileAccountSheet(
  BuildContext context, {
  required String name,
  String? email,
  required String roleLabel,
  Future<void> Function()? onLogout,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final p = ctx.sl;
      final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
      return Container(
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
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle, gradient: p.gradient),
                      child: Text(initial,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: p.title),
                          Text(roleLabel, style: p.caption),
                          if (email != null && email.isNotEmpty)
                            Text(email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: p.caption),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Icon(Icons.notifications_none_rounded,
                        color: p.accent, size: 22),
                    const SizedBox(width: 12),
                    Expanded(child: Text('Notifikasi', style: p.title)),
                    TextButton(
                      onPressed: () async {
                        final token =
                            await NotificationService.enableAndRegisterDevice();
                        if (!ctx.mounted) return;
                        ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                          content: Text(token == null
                              ? 'Notifikasi belum aktif. Periksa izin aplikasi.'
                              : 'Notifikasi aktif.'),
                        ));
                      },
                      child: const Text('Aktifkan'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const SLThemePicker(),
                if (onLogout != null) ...[
                  const SizedBox(height: 22),
                  SLGhostButton(
                    label: 'Keluar',
                    icon: Icons.logout_rounded,
                    color: p.danger,
                    height: 50,
                    onPressed: () async {
                      Navigator.pop(ctx);
                      final yes = await showSLConfirm(
                        context,
                        title: 'Keluar dari akun?',
                        message: 'Kamu perlu masuk lagi untuk memakai aplikasi.',
                        confirmLabel: 'Keluar',
                        danger: true,
                        icon: Icons.logout_rounded,
                      );
                      if (yes) await onLogout();
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
}
