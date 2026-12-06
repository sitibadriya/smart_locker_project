import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/theme/sl_palette.dart';
import '../screens/mobile/login/mobile_login_screen.dart';
import '../widgets/common/sl_background.dart';
import '../widgets/common/sl_notification_gate.dart';
import '../widgets/common/sl_notification_host.dart';
import '../services/auth_service.dart';
import 'mobile_layout.dart';

/// Gerbang autentikasi Mobile: Firebase Authentication -> profil Firestore -> UI sesuai role.
class MobileAuthGate extends StatelessWidget {
  const MobileAuthGate({super.key});

  Future<MobileSession?> _signIn(
    MobileRole selectedRole,
    String email,
    String password,
  ) async {
    await AuthService.signIn(email, password);
    final user = AuthService.currentUser;
    if (user == null) return null;

    final profile = await AuthService.loadProfile(user);
    final actualRole = profile.role == AppRole.admin
        ? MobileRole.admin
        : MobileRole.sarpras;

    // Pilihan role di layar login hanya untuk navigasi; role resmi berasal dari Firestore.
    if (actualRole != selectedRole) {
      await AuthService.signOut();
      throw Exception('Role akun tidak sesuai dengan pilihan. Silakan pilih ${profile.roleLabel}.');
    }

    return MobileSession(
      role: actualRole,
      name: profile.name,
      email: profile.email,
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthService.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const _MobileAuthLoading();
        }

        final user = authSnapshot.data;
        if (user == null) {
          return MobileLayout(onSignIn: _signIn, onLogout: AuthService.signOut);
        }

        return FutureBuilder<AppUserProfile>(
          key: ValueKey(user.uid),
          future: AuthService.loadProfile(user),
          builder: (context, profileSnapshot) {
            if (profileSnapshot.connectionState == ConnectionState.waiting) {
              return const _MobileAuthLoading();
            }

            if (profileSnapshot.hasError || !profileSnapshot.hasData) {
              final message = profileSnapshot.error?.toString() ??
                  'Profil pengguna tidak dapat dibaca.';
              return _MobileAccessDenied(message: message);
            }

            final profile = profileSnapshot.data!;
            // Izin notifikasi ditanyakan SEBELUM aplikasi dibuka; banner
            // notifikasi baru tampil selama aplikasi terbuka.
            return SLNotificationGate(
              child: SLNotificationHost(
                child: MobileLayout(
                  requireLogin: false,
                  isSarpras: profile.role == AppRole.sarpras,
                  userName: profile.name,
                  userEmail: profile.email,
                  onLogout: AuthService.signOut,
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _MobileAuthLoading extends StatelessWidget {
  const _MobileAuthLoading();

  @override
  Widget build(BuildContext context) => const SLBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Center(child: CircularProgressIndicator()),
        ),
      );
}

class _MobileAccessDenied extends StatelessWidget {
  final String message;
  const _MobileAccessDenied({required this.message});

  @override
  Widget build(BuildContext context) => SLBackground(
        child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.gpp_bad_outlined, color: Colors.redAccent, size: 52),
                const SizedBox(height: 16),
                Text('Akses ditolak', style: TextStyle(color: context.sl.text, fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Text(message, textAlign: TextAlign.center, style: TextStyle(color: context.sl.textDim)),
                const SizedBox(height: 22),
                ElevatedButton.icon(
                  onPressed: AuthService.signOut,
                  icon: const Icon(Icons.logout),
                  label: const Text('Keluar'),
                ),
              ],
            ),
          ),
        ),
        ),
      );
}
